extends Node3D
## Sinais p/ construir o jogo em cima (ligar no editor ou por codigo):
signal porta_alternada(id: String, aberta: bool)
signal luz_alternada(comodo: String, acesa: bool)
signal peca_colocada(id: String)
signal peca_devolvida(id: String)
signal comodo_mudou(nome: String)
## Eventos p/ a logica do MVP: telefone tocou (mae atende com
## falar_telefone) e filho baguncou (mae faz a pose de "nao").
signal telefone_tocou
signal campainha_tocou
signal filho_baguncou(motivo: String)
## Tour do apartamento MOBILIADO (layout do video de 15 s) com a mae
## jogavel e o filho como NPC de presenca na sala/cozinha
## (filho_npc.gd: passeia entre waypoints, olha pra mae, segue um
## pouco e volta pro ponto dele; sem logica de jogo ainda).
## Voce comeca do lado de fora e abre a porta de entrada. A mobilia
## continua interativa pelo papel de inventario (prancheta na
## entrada, ou tecla I): pecas colocadas podem ser pegas/movidas (E)
## e devolvidas (F) SO no modo inventario (Fase B1: I/Tab/papel liga
## o modo, fechar a lista mantem, I de novo desliga); fora dele, E em
## movel so faz a interacao normal (sentar, deitar, abrir, ligar).
## Portas (entrada + internas) e interruptores por comodo: mirar + E.
## Para voltar a nascer com a casa vazia: NASCER_MOBILIADA = false.
##
## Coordenadas das constantes: planta do Blender (x, y, altura),
## apartamento de 10 x 6 m. Conversao p/ Godot: (x, altura, -y).

const CozinhaInterativa := preload("res://cozinha_interativa.gd")
const CasaInterativa := preload("res://casa_interativa.gd")
const VisitaEvento := preload("res://visita_evento.gd")
const FaseAPlaceholders := preload("res://fase_a_placeholders.gd")
const CozinhaRotina := preload("res://cozinha_rotina.gd")
const ComandoComer := preload("res://comando_comer.gd")
const LogicaDia := preload("res://logica_dia.gd")
const SaveCampanha := preload("res://save_campanha.gd")
const HudNova := preload("res://hud_nova.gd")
# Fase F (Lista 2): medir e quick wins — modulos proprios, main so liga
const QualidadeVisual := preload("res://qualidade_visual.gd")
const OverlayPerformance := preload("res://overlay_performance.gd")
const DirecaoLuz := preload("res://direcao_luz.gd")
# Fase G (Lista 2): leveza estrutural — modulo proprio
const LevezaEstrutural := preload("res://leveza_estrutural.gd")
# Fase H (Lista 2): bonito sem pesar — modulo proprio
const BelezaVisual := preload("res://beleza_visual.gd")
# Fase I (Lista 2): exterior vivo + condominio + cutscene
const ExteriorVivo := preload("res://exterior_vivo.gd")
# P1.2: prototipo de backdrop (so com --backdrop-prototipo)
const BackdropPrototipo := preload("res://backdrop_prototipo.gd")
const DiretorCutscene := preload("res://diretor_cutscene.gd")
# Fase J (Lista 2): pedidos das filhas — modulo proprio ligado
# nas APIs finais (saldo/rotina/save da campanha; relogio pausa)
const PedidosFilhas := preload("res://pedidos_filhas.gd")
const Pracinha := preload("res://pracinha.gd")
const ModoDev := preload("res://modo_dev.gd")  # N13/N14
const TelaComandosScript := preload("res://tela_comandos.gd")
const PrefsAcessibilidade := preload(
    "res://preferencias_acessibilidade.gd")  # N21

## Ajuste 1: comodo atual e so estado interno (sinal
## comodo_mudou); entrar num comodo nao mostra titulo nem
## legenda na tela -- a casa se le andando, guia e o H.
const PONTOS := [
    {"nome": "Entrada", "pos": Vector2(-0.9, 1.05), "raio": 1.8},
    {"nome": "Sala de estar", "pos": Vector2(2.3, 1.8), "raio": 2.4},
    {"nome": "Cozinha e jantar", "pos": Vector2(1.9, 4.9), "raio": 1.9},
    {"nome": "Quarto principal", "pos": Vector2(7.6, 4.6), "raio": 2.1},
    {"nome": "Escritorio", "pos": Vector2(8.8, 1.6), "raio": 1.7},
    {"nome": "Banheiro", "pos": Vector2(6.5, 1.5), "raio": 1.4},
]

## Paredes e fixos: [x1, y1, x2, y2, altura] (planta do Blender).
## Vaos = porta de entrada, abertura do corredor e portas internas
## (a folha de cada porta tem colisao propria e gira junto).
const CAIXAS := [
    # paredes externas; oeste com vao da porta de entrada (y 0.60-1.50)
    [0.0, -0.08, 10.08, 0.08, 2.7],
    [0.0, 5.92, 10.08, 6.08, 2.7],
    [-0.08, 0.0, 0.08, 0.60, 2.7], [-0.08, 1.50, 0.08, 6.08, 2.7],
    [9.92, 0.0, 10.08, 6.08, 2.7],
    # divisorias internas
    [4.42, 0.0, 4.58, 2.4, 2.7], [4.42, 3.6, 4.58, 6.0, 2.7],
    [5.42, 0.0, 5.58, 1.2, 2.7], [5.42, 2.0, 5.58, 3.9, 2.7],
    [5.42, 4.7, 5.58, 6.0, 2.7],
    [5.5, 3.12, 8.0, 3.28, 2.7], [8.8, 3.12, 10.0, 3.28, 2.7],
    [7.42, 0.0, 7.58, 3.2, 2.7],
    # cozinha fixa justa (bancada/armarios) e banheiro alinhado:
    # bancada 0,90x0,50 tampo a 0,88 na parede sul oeste, vaso no
    # leste com eixo a 0,40 m da parede (referencias no README)
    [0.08, 5.26, 4.42, 5.94, 0.96],  # bancada norte do L (ate a parede leste)
    [5.63, 0.08, 6.57, 0.62, 0.95],  # bancada/cuba do banheiro
    [6.79, 0.08, 7.25, 0.84, 0.85],  # vaso + caixa acoplada
    # vidro sul do box: so o painel oeste fixo; a folha leste
    # (x 5,90-6,50) e a porta interativa do casa_interativa.gd
    # abrindo p/ dentro (antes box fechado sem porta, chuveiro
    # inalcancavel -- print do Lukas 2026-12-26)
    [5.48, 2.16, 5.92, 2.24, 2.10],
    [6.46, 2.16, 6.54, 3.20, 2.10],
]

## Fixos que respondem ao olhar: [nome, x1, y1, x2, y2, altura]
const FIXOS := [
    ["Bancada em L da cozinha", 3.77, 4.53, 4.42, 5.26, 0.97],
    # guarda-roupa do escritorio removido a pedido do Lukas
    # (2026-12-26: "como e so um escritorio nao e necessario"):
    # modelo saiu do quarto_2_fixo.glb e a colisao/texto daqui
]

## Portas interativas: id, nome, GLB, dobradica (planta), folha
## [largura, altura, espessura], centro local da folha no pivo (Godot),
## angulo aberto (rad, rotacao Y do pivo).
const PORTAS := [
    {"id": "entrada", "nome": "Porta de entrada", "glb": "porta_entrada.glb",
     "dobradica": Vector2(0.04, 0.60), "folha": Vector3(0.06, 2.1, 0.90),
     "centro_local": Vector3(0.0, 1.05, -0.45), "aberto": -1.85},
    {"id": "banheiro", "nome": "Porta do banheiro", "glb": "porta_banheiro.glb",
     "dobradica": Vector2(5.5, 1.2), "folha": Vector3(0.05, 2.1, 0.80),
     "centro_local": Vector3(0.0, 1.05, -0.40), "aberto": -1.75},
    # quarto principal: dobradica no batente NORTE e folha abrindo
    # ate encostar na parede oeste (169 graus). Antes a dobradica
    # era no sul e a folha aberta apontava p/ dentro do quarto,
    # bloqueando a passagem da lateral oeste p/ o pe da cama
    # (print do Lukas 2026-12-26: "nessa parte eu nao consigo
    # passar"). "folha_yaw" vira o GLB (que nasce p/ -Z) p/ +Z.
    {"id": "quarto_principal", "nome": "Porta do quarto principal",
     "glb": "porta_quarto_principal.glb",
     "dobradica": Vector2(5.5, 4.7), "folha": Vector3(0.05, 2.1, 0.80),
     "centro_local": Vector3(0.0, 1.05, 0.40), "aberto": 2.95,
     "folha_yaw": PI},
    # quarto 2: dobradica no lado leste do vao (revisao das
    # portas 2026-12-25; o guarda-roupa fixo que ficava no canto
    # noroeste do escritorio foi removido em 2026-12-26)
    {"id": "quarto_2", "nome": "Porta do quarto 2", "glb": "porta_quarto_2.glb",
     "dobradica": Vector2(8.8, 3.2), "folha": Vector3(0.80, 2.1, 0.05),
     "centro_local": Vector3(-0.40, 1.05, 0.0), "aberto": 1.75},
]

## Luzes por comodo: [comodo, x, y, altura, cor, energia, alcance]
const LUZES := [
    ["sala", 2.25, 1.6, 2.45, Color(1.0, 0.86, 0.68), 1.15, 7.0],
    ["sala", 2.2, 0.45, 1.7, Color(0.92, 0.96, 1.0), 0.75, 5.0],
    ["cozinha", 2.1, 4.9, 2.4, Color(1.0, 0.88, 0.7), 1.05, 6.5],
    ["cozinha", 2.0, 5.55, 1.7, Color(0.92, 0.96, 1.0), 0.65, 4.5],
    ["corredor", 5.0, 3.0, 2.45, Color(1.0, 0.88, 0.72), 0.85, 4.5],
    ["banheiro", 6.5, 1.6, 2.45, Color(0.95, 0.97, 1.0), 0.95, 4.5],
    ["quarto_principal", 7.8, 4.7, 2.45, Color(1.0, 0.87, 0.7), 1.05, 6.5],
    ["quarto_principal", 7.8, 5.55, 1.7, Color(0.92, 0.96, 1.0), 0.65, 4.5],
    ["quarto_2", 8.8, 1.6, 2.45, Color(1.0, 0.88, 0.72), 0.95, 5.5],
    ["quarto_2", 8.7, 0.45, 1.7, Color(0.92, 0.96, 1.0), 0.6, 4.0],
]
const NOMES_COMODOS := {
    "sala": "da sala", "cozinha": "da cozinha", "corredor": "do corredor", "exterior": "do exterior",
    "banheiro": "do banheiro", "quarto_principal": "do quarto principal",
    "quarto_2": "do quarto 2",
}
## Interruptores: [comodo, x, y, altura, rotacao_y_da_placa]
## Referencia residencial (NBR 5410 / guias, ver README): centro a
## 1,10-1,20 m, ~0,15 m do batente, lado da fechadura, nunca atras
## da folha aberta nem de movel fixo. Revisao 2026-12-25: altura
## 1,25 -> 1,15; cozinha saiu da parede oeste (longe da circulacao)
## para a divisoria junto a abertura do corredor; quarto_2 estava
## DENTRO do vao da porta (x=8,18, porta x 8,0-8,8) flutuando.
## Com a remocao do guarda-roupa do escritorio (2026-12-26), o
## interruptor dele voltou para dentro do escritorio, na parede
## norte ao lado da fechadura e fora do giro da folha.
const INTERRUPTORES := [
    ["sala", 0.09, 1.68, 1.15, PI / 2.0],
    ["cozinha", 4.41, 3.78, 1.15, -PI / 2.0],
    ["corredor", 4.59, 3.78, 1.15, PI / 2.0],
    ["banheiro", 5.41, 2.18, 1.15, -PI / 2.0],
    # quarto principal: lado da fechadura (sul), fora do giro da
    # folha que agora encosta na parede oeste ao norte da porta
    ["quarto_principal", 5.59, 3.72, 1.15, PI / 2.0],
    ["quarto_2", 7.82, 3.11, 1.15, 0.0],
]

## Colisao mais perdoadora que a caixa visual (por prefixo de id).
## Varredura 2026-12-26 (pedido do Lukas, foco nos assentos):
## sofa/poltrona tinham colisao bem menor que o visual (0,92x2,00
## p/ 1,10x2,43 e 0,72 p/ 1,03) -- dava p/ atravessar as pontas
## do sofa e os bracos da poltrona. Agora a caixa acompanha o
## visual com ~3 cm de folga p/ dentro.
const AJUSTE_COLISAO := {
    "sofa": [1.04, 2.34, 0.88], "poltrona": [0.98, 0.98, 0.88],
    "mesa_centro": [0.56, 1.38, 0.50], "mesa_jantar": [1.44, 0.86, 0.80],
    "cadeira_jantar": [0.40, 0.42, 1.00], "banqueta": [0.36, 0.36, 0.76],
    "cadeira_escritorio": [0.40, 0.40, 1.09],
    "planta": [0.42, 0.42, 1.10], "luminaria_chao": [0.30, 0.30, 1.90],
    "estante": [0.34, 0.96, 2.10], "rack_tv": [0.48, 2.04, 1.63],
    # cama_casal ja na escala do moveis.json (1,44 x 1,86 m)
    "cama_casal": [1.39, 1.81, 0.85], "cama_solteiro": [2.00, 0.99, 0.85],
    "escrivaninha": [1.44, 0.50, 0.85], "geladeira": [0.82, 0.72, 1.90],
    "microondas": [0.52, 0.38, 0.32],
}
const AJUSTE_COLISAO_OFFSET := {"luminaria_chao": Vector2(-0.42, 0.0)}
## Posicoes do layout original (so p/ screenshot "montada" e testes).
const AJUSTE_POSICAO := {
    # ajuste pre-Lista4: sofa +0,25m p/ frente (era -0.30)
    "sofa": Vector2(-0.05, -0.05), "mesa_centro": Vector2(0.28, 0.0),
    "poltrona": Vector2(-0.40, 0.20),
    "rack_tv": Vector2(-0.03, 0.0), "estante": Vector2(0.08, 0.0), "luminaria_chao": Vector2(-0.18, 0.0),
    "mesa_jantar": Vector2(0.25, 0.0), "cadeira_jantar": Vector2(0.25, 0.0),
    # banquetas ao longo da perna leste do L; geladeira no final do L
    "banqueta": Vector2(-0.70, 0.0),
    "geladeira": Vector2(0.19, -1.472),
}
## Yaw do layout de referencia (geladeira de frente p/ oeste no fim do L).
const AJUSTE_YAW := {"geladeira": -PI / 2.0}
## Centro sugerido da geladeira no final do L (planta) e yaw.
const GELADEIRA_FIM_L := Vector2(4.04, 4.09)

## Superficies onde peca de apoio (micro-ondas) pode assentar:
## [x1, y1, x2, y2, altura do tampo] na planta do Blender.
const SUPORTES := [
    [0.05, 5.26, 4.42, 5.94, 0.96],   # bancada norte do L
    [3.77, 4.53, 4.42, 5.26, 0.96],   # tampo da perna leste do L
    [5.65, 0.10, 6.55, 0.60, 0.88],   # bancada do banheiro (tampo 0,88)
]
## Altura do tampo de pecas colocadas que servem de apoio (prefixo).
const SUPERFICIE_PECA := {
    "mesa_jantar": 0.76, "mesa_centro": 0.46, "escrivaninha": 0.77,
    "mesa_cabeceira": 0.58, "rack_tv": 0.55,
}
## Distancia de selecao (Lukas, 2026-12-29: "diminuir a
## distancia em que a selecao alcanca... o apartamento e
## pequeno, entao quanto menor for a distancia de colisao
## melhor, principalmente pra pegar as coisas"). Era
## ALCANCE 3.4 + folga escondida de 0.4 = 3.8 m do peito:
## atravessava a sala inteira e o prompt acendia de longe.
## Agora o valor E o alcance efetivo (sem folga): 1.6 m do
## peito (y 1.2) cobre item no fundo da bancada (~1.0),
## controle na mesa de centro (~1.1) e item no chao a
## ~0.9 m na horizontal (~1.5), mas exige estar perto de
## verdade. O snap K46 continua ajudando na MIRA (tolerancia
## perpendicular), nao na distancia. Excecoes nomeadas:
## - arrumar (modo inventario/camera livre K47): a camera
##   voa e pegar movel e gesto de arrumacao, nao de mao;
##   2.6/2.2 (pesada) em vez dos 3.8/3.0 efetivos de antes.
## - TV com o controle na mao: controle remoto e remoto,
##   ligar do sofa (B6) continua valendo a 4.2 m; sem o
##   controle a TV segue o alcance da mao.
## Os prompts T de lavar roupa/banho NAO vem daqui: sao
## raio proprio de historia_banho_foto_roupa.gd
## (acao_ritual, 1.35/1.45 m das ancoras do banheiro).
const ALCANCE := 1.6
const ALCANCE_PESADA := 1.35
const ALCANCE_ARRUMAR := 2.6
const ALCANCE_PESADA_ARRUMAR := 2.2
const ALCANCE_CONTROLE_TV := 4.2
## K46 snap de mira: raio fino no centro errava item pequeno/
## raso (xicara r=0,06, prato h=0,05) e a reclamacao era
## "coisas longe, ela nao pega nada". Se o raio exato nao
## acha pegavel (ou acha so a superficie atras dele), o item
## pegavel mais perto do eixo da mira dentro desta tolerancia
## perpendicular vira o alvo -- mesmo alcance, mesma oclusao
## (parede/porta fechada bloqueiam), sem teleporte. Histerese
## segura o alvo pra nao flipar entre vizinhos.
const SNAP_TOL_MIN := 0.11
const SNAP_TOL_MAX := 0.17
const SNAP_HISTERESE := 1.35
const PAPEL_POS := Vector2(0.35, 3.68)  # prancheta na parede oeste, entre sala e estante (planta); K2: era y 3,45 e com o sofa deixava faixa de 6 cm p/ o centro da capsula na entrada -- 3,68 abre a passagem
## Esta build nasce mobiliada (layout do video sem a planta_2,
## que atravessava parede/bancada, + escritorio montado no
## segundo quarto); o resto continua no inventario.
## false = casa vazia. FONTE UNICA das contagens (auditoria
## 2026-12-29: comentario dizia 16, check cravava 15, inventario
## esperava 25 com 24 reais): total = pecas do moveis.json
## menos PECAS_REMOVIDAS; colocadas ao nascer = LAYOUT_INICIAL.
const NASCER_MOBILIADA := true
## Pecas do catalogo fora do jogo por decisao do Lukas (a
## estante de livros da cozinha saiu no ajuste pre-Lista 4;
## K19/livros continua). Nao entram em _pecas nem no inventario.
const PECAS_REMOVIDAS := ["estante"]
## Layout inicial: [id, posicao na planta ou null = centro
## original do moveis.json, yaw]. _montar_layout_video le daqui
## e os checks contam daqui -- sem numero cravado em 3 lugares.
const LAYOUT_INICIAL := [
    ["sofa", null, 0.0], ["mesa_centro", null, 0.0],
    ["rack_tv", null, 0.0], ["planta_1", null, 0.0],
    ["geladeira", null, 0.0], ["cama_casal", null, 0.0],
    ["mesa_cabeceira_1", null, 0.0],
    ["mesa_cabeceira_2", null, 0.0],
    ["mesa_jantar", Vector2(2.10, 4.15), 0.0],
    ["cadeira_jantar_1", Vector2(1.72, 3.43), 0.0],
    ["cadeira_jantar_2", Vector2(2.48, 3.43), 0.0],
    ["escrivaninha", Vector2(8.45, 0.42), 0.0],
    ["cadeira_escritorio", Vector2(8.45, 1.05), 0.0],
    ["planta_q2", Vector2(9.55, 0.45), 0.0],
    ["microondas", Vector2(4.10, 4.90), -PI / 2.0],
]
## Assentos (prefixo do id): [frente local (Godot, yaw 0),
## recuo da origem da mae, altura real do tampo do assento
## (medida na malha), recuo da origem do filho, deslocamento
## lateral do filho, prioridade do filho (menor primeiro)].
## Sofa encara +X (TV a leste), tampo da almofada a 0,50 m;
## cadeira de jantar encara -Z (norte da planta, p/ a mesa),
## assento a 0,52 m; poltrona 0,50 m; banqueta 0,75 m (alta:
## ultima opcao p/ o filho); cadeira do escritorio encara +Z
## (sul da planta), 0,50 m. Perto do assento, E senta a mae;
## de longe, E continua pegando a peca p/ mover. O filho senta
## no meio do sofa (as pontas tem almofada solta alta); se a
## mae ou o gato estiverem nele, o assento sai da lista dele.
const ASSENTOS := {
    "sofa": [Vector3(1, 0, 0), 0.22, 0.505, 0.08, 0.0, 0],
    "cadeira_jantar": [Vector3(0, 0, -1), 0.02, 0.537, -0.02, 0.0, 1],
    "poltrona": [Vector3(1, 0, 0), 0.15, 0.49, 0.0, 0.0, 2],
    "banqueta": [Vector3(-1, 0, 0), 0.0, 0.748, 0.0, 0.0, 3],
    "cadeira_escritorio": [Vector3(0, 0, 1), 0.0, 0.49, 0.0, 0.0, 4],
}
## Contato do bumbum da mae na pose sentar (medido na malha
## posada: quadril 0,442, ponto mais baixo do quadril 0,285).
## Origem sentada = altura_assento - CONTATO: sem isso ela
## afundava 20+ cm no sofa/cadeiras (origem no chao).
const CONTATO_SENTAR_MAE := 0.285
const DISTANCIA_SENTAR := 1.7
## Ponto de preparar bebida: em frente a perna leste da bancada
## em L (planta), encarando a bancada; as maos alcancam o tampo.
const PREPARAR_POS := Vector2(3.22, 4.90)
## Total de pecas esperado (catalogo - removidas), lido do
## moveis.json em _criar_moveis_ocultos: fonte unica da contagem.
var _total_pecas_esperado := 0

var _jogador: CharacterBody3D
var _filho: CharacterBody3D
var _camera: Camera3D
# Ajuste 1: caixa de ajuda, titulo e legenda de comodo
# NAO sao mais criados (guia so no painel H; comodo nao
# anuncia na tela). Vars ficam null p/ os modulos que
# ainda consultam com guarda nao quebrarem.
var _ajuda: Label
var _interagiu := false  # 1a interacao fecha a ajuda se aberta
var _legenda: Label
var _titulo: Label
var _prompt: Label
var _mira_label: Label  # K46: ponto de mira com estado
var _snap_alvo := ""    # K46: ultimo alvo do snap (histerese)
var _mirada_via_snap := false
var _destaque_estado := 0  # 0 ciano, 1 verde, 2 vermelho
var _ponto_atual := ""
var _pecas := {}        # id -> {..., colocada: bool}
var _ordem_pecas: Array = []
var _caixas_godot: Array = []
var _portas := {}       # id -> {pivo, aberta, nome, tween}
var _luzes := {}        # comodo -> [OmniLight3D]
var _luz_acesa := {}    # comodo -> bool
var _teclas := {}       # comodo -> MeshInstance3D da tecla
var _lampadas := {}     # comodo -> [[MeshInstance3D, materiais originais]]
var _mirada := ""       # "peca:<id>" "porta:<id>" "interruptor:<comodo>"
                        # "papel" "fixo:<nome>"
var _carregando := ""
var _posicionando := "" # id da peca fantasma vinda do inventario
var _fantasma_valido := false
var _fantasma_sem_visao := false
var _yaw := 0.0         # yaw da peca carregada/fantasma
var _aviso_ate := 0.0
var _inventario: PanelContainer
var _modo_inventario := false  # Fase B1: arrumar a casa (pegar/mover/
                        # devolver movel) so com o modo ativo; a lista
                        # aberta e parte dele, fechar a lista mantem
                        # o modo p/ mirar/pegar, I/Tab de novo desliga
var _botoes_inv := {}
# K47: camera livre em 1a pessoa SO dentro do modo
# inventario (lista aberta ou arrumando); fora dele nao
# existe -- sair do modo restaura camera/pessoa/mira.
var _cam_livre := false
var _camera_jogador: Camera3D  # camera da mae, guardada
var _camera_livre_no: Camera3D
var _livre_yaw := 0.0
var _livre_pitch := 0.0
var _antes_inventario := {}  # snapshot p/ restaurar exato
var _origem_posicionando := {}  # peca pegada: onde ela estava
var _entrada_livre_touch := Vector2.ZERO
var _status_ctrl := false  # K47: CTRL segurado = status rapido
var _papel_raiz: Node3D
var _papel_forma: CollisionShape3D
var _papel_aabb: AABB
var _papel_usado := true  # ajuste pre-Lista4: caixa inicial removida  # caixa/prancheta some apos o 1o uso do papel
var _gato: Node3D  # gato_npc.gd (4 rotinas em ronda)
var _sentado_em := ""        # id da peca onde a mae esta sentada
var _pos_antes_sentar := Vector3.ZERO
var _deitada_em := ""        # "cama_casal" enquanto deitada/levantando
var _levantando := false     # transicao de levantar em curso
var _deitar_geracao := 0     # invalida timer de expressao antigo
var _cobertor: Node3D        # cobertor drapeado, filho do no da cama
var _cobertor_tween: Tween
## Ajuste 4: o atalho antigo (E na bancada = bebida do
## nada) foi aposentado. _preparando fica sempre false
## (guardas antigos consultam); a animacao preparar_bebida
## agora e o gesto de BEBER o cafe pronto do copo.
var _preparando := false
## So o beber (E/T com copo pronto na mao) incrementa;
## a logica observa esta sequencia e paga o K37.
var _cafe_concluido_seq := 0
var _mat_destaque: StandardMaterial3D
var _mat_fantasma_ok: StandardMaterial3D
var _mat_fantasma_ruim: StandardMaterial3D
var _modo_menu := false  # fundo vivo da tela de titulo (menu.gd)
var _cozinha  # cozinha_interativa.gd: portas/gavetas/utensilios
var _casa  # casa_interativa.gd: banheiro/guarda-roupa/escritorio/sala
var _visita  # visita_evento.gd: evento aleatorio da campainha
var _fase_a  # fase_a_placeholders.gd: assets/placeholders A1-A7
var _rotina  # cozinha_rotina.gd: rotina de cozinhar C1-C9 (Fase C)
var _logica  # logica_dia.gd: Fase D (relogio/nec./filho/divida/trabalho/eventos)
var _save  # save_campanha.gd: Fase E (save pelo celular)
var _celular_interativo := false  # aberto pelo C (mouse solto)
var _cobertor_filho: Node3D  # cobertor do lado oeste da cama
var _sentar_tween: Tween
var _pausa: PanelContainer
var _hud_nova  # hud_nova.gd: barra/paineis/touch (HUD nova)
var _caixa_save_pausa: VBoxContainer  # save mora na pausa (D1)
var _telefone_ativo := false   # mae falando no telefone
var _telefone_geracao := 0     # invalida timer de ligacao antiga
var _bocejando_para_cama := false  # bocejo antes de deitar
var _motivo_layout := ""  # por que o F9 recusou (aviso honesto)
var _exaustao_teste := 0       # tecla 4 gira 0 / 0,5 / 0,85
var _qualidade  # qualidade_visual.gd: F4 adaptativa (menu/pausa)
var _qualidade_forcada := -1  # --qualidade= de debug/medicao
var _overlay    # overlay_performance.gd: F1 (F3, desligado padrao)
var _direcao_luz  # direcao_luz.gd: F5 paleta/luz/hora (aplicar_hora)
var _leveza  # leveza_estrutural.gd: Fase G (luzes/invisivel/fusao)
var _beleza  # beleza_visual.gd: Fase H (AO/bakes/rim/efeitos)
var _exterior_vivo  # exterior_vivo.gd: Fase I (diorama/condominio)
var _backdrop_proto  # backdrop_prototipo.gd: P1.2 (flag, off)
var _diretor  # diretor_cutscene.gd: Fase I (abertura/fim de dia)
var _pedidos  # pedidos_filhas.gd: Fase J (roupa filho/espelho/mercado)
var _pracinha  # pracinha.gd: K9 pracinha na area do taxi
var _tempo_comodo := 1.0  # G2: comodo atual 10x/s basta
var _tempo_mira := 1.0     # G2: raycast da mira sob demanda
var _mira_cam_pos := Vector3.INF
var _mira_cam_dir := Vector3.ZERO

func B(x: float, y: float, altura: float = 0.0) -> Vector3:
    return Vector3(x, altura, -y)

func _ready() -> void:
    _modo_menu = has_meta("modo_menu") and bool(get_meta("modo_menu"))
    _jogador = $Jogador
    _filho = $Filho
    _camera = $Jogador/PivoCamera/BracoCamera/Camera3D
    _mat_destaque = _material_brilho(Color(0.35, 0.9, 1.0, 0.28),
        Color(0.2, 0.75, 0.9))
    _mat_fantasma_ok = _material_brilho(Color(0.3, 1.0, 0.45, 0.45),
        Color(0.15, 0.8, 0.3))
    _mat_fantasma_ruim = _material_brilho(Color(1.0, 0.3, 0.3, 0.45),
        Color(0.85, 0.15, 0.15))
    _ajustar_sombras()
    _criar_chao_externo()
    _criar_colisao_fixa()
    _criar_portas()
    _criar_moveis_ocultos()
    _criar_cobertor()
    # _criar_papel() removido (ajuste pre-Lista4, Lukas)
    _criar_luzes_e_interruptores()
    _coletar_lampadas()
    _soltar_gato()
    if not _modo_menu:
        _criar_hud()
        _criar_inventario()
        _criar_pausa()
    if NASCER_MOBILIADA:
        _montar_layout_video()
    _criar_cozinha_interativa()
    _criar_casa_interativa()
    _criar_fase_a()
    _criar_rotina()
    if not _modo_menu:
        _visita = VisitaEvento.new()
        _visita.name = "VisitaEvento"
        add_child(_visita)
        _visita.setup(self)
    if not _modo_menu:
        _logica = LogicaDia.new()
        _logica.name = "LogicaDia"
        add_child(_logica)
        _logica.setup(self)
        _save = SaveCampanha.new()
        _save.name = "SaveCampanha"
        add_child(_save)
        _save.setup(self)
        _configurar_processos_modais()
        _atualizar_botoes_inventario()
    _criar_fase_f()
    _criar_fase_i_pre()
    _criar_fase_h_pre()
    _criar_fase_g()
    _criar_fase_h_pos()
    _criar_backdrop_prototipo()
    _criar_fase_i_pos()
    _criar_fase_j()
    # testes/screenshots seguram o NPC; no jogo ele anda sozinho
    for a in OS.get_cmdline_user_args():
        if a in ["--validar", "--teste-interacao",
                "--teste-ajuste3", "--teste-ajuste4",
                "--teste-ajuste5",
                "--teste-fase-c", "--teste-fase-d"] \
                or a.begins_with("--screenshot"):
            _filho.definir_ativo(false)
            _gato.definir_ativo(false)
    _jogador.visao_alternada.connect(_ao_alternar_visao)
    _jogador.animacao_terminada.connect(_ao_animacao_terminada)
    _jogador.animacao_cancelada.connect(_ao_animacao_cancelada)
    _filho.baguncou.connect(_ao_filho_baguncou)
    # comeca do lado de fora, de frente para a porta de entrada fechada
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    if _modo_menu:
        # fundo do menu nao precisa de sombra do sol: e a segunda
        # renderizacao da cena inteira, cara no notebook fraco
        var sol := get_node_or_null("Sol") as DirectionalLight3D
        if sol:
            sol.shadow_enabled = false
        return
    Audio.tocar_musica_jogo()
    # validacao SO sob demanda: rodar a suite inteira a cada F5
    # pesava a abertura no notebook fraco (build de 2026-12-26
    # "nao abriu" la). --validar / --teste-interacao rodam tudo.
    var args := OS.get_cmdline_user_args()
    if args.has("--validar") or args.has("--teste-interacao"):
        # await: _validar espera _testar_visoes (avaliacao J);
        # sem esperar aqui, a sequencia de interacao comecava
        # no meio do validar e os dois disputavam o estado
        await _validar()
    _modo_screenshot()
    _modo_hud_foto()
    _modo_medir()
    _modo_teste_interacao()
    _modo_teste_menu()
    if args.has("--teste-ajuste2"):
        # atalho de desenvolvimento: so o Ajuste 2
        _modo_teste_ajuste2()
    if args.has("--teste-ajuste3"):
        # atalho de desenvolvimento: so o Ajuste 3
        # (com cozinhar de verdade na panela unica)
        _modo_teste_ajuste3()
    if args.has("--teste-ajuste4"):
        # atalho de desenvolvimento: so o Ajuste 4
        # (cafe completo com mira/E reais)
        _modo_teste_ajuste4()
    if args.has("--teste-ajuste5"):
        # atalho de desenvolvimento: so o Ajuste 5
        # (agua so com copo na cozinha, T real)
        _modo_teste_ajuste5()
    if args.has("--teste-k46"):
        # atalho de desenvolvimento: so o K46
        # (snap de mira + fantasma verde/vermelho)
        await _testar_k46_snap()
        print("TESTE_K46_FIM")
        get_tree().quit()
        return
    if args.has("--teste-acao-unica"):
        # botao unico de acao (2026-12-29): toque confirma
        # a mira sem mouse capturado, igual ao celular
        if _hud_nova and _hud_nova.get("_controles"):
            await _hud_nova._controles.testar_acao_unica()
        return
    if args.has("--teste-distancia-braco"):
        # atalho de desenvolvimento: so distancia de
        # selecao menor + braco em 1a pessoa (2026-12-29)
        await _testar_distancia_braco()
        print("TESTE_DISTANCIA_BRACO_FIM")
        get_tree().quit()
        return
    if args.has("--teste-k47"):
        # atalho de desenvolvimento: so o K47
        # (camera livre do inventario + status no CTRL)
        await _testar_k47_inventario()
        print("TESTE_K47_FIM")
        get_tree().quit()
        return
    if args.has("--teste-k45"):
        # atalho de desenvolvimento: so o K45
        # (gesto da mao na cozinha + receitas)
        _montar_layout_video()
        await get_tree().physics_frame
        await _testar_k45_receitas()
        print("TESTE_K45_FIM")
        get_tree().quit()
        return
    if args.has("--teste-fase-c"):
        # atalho de desenvolvimento: so a rotina C1-C9
        _modo_teste_fase_c()
    if args.has("--teste-correcoes"):
        # atalho de desenvolvimento: Fases B+C + correcoes
        _modo_teste_correcoes()
    if args.has("--teste-fase-d"):
        # atalho de desenvolvimento: so a Fase D (D1-D8)
        _modo_teste_fase_d()
    if args.has("--teste-fase-e"):
        # atalho de desenvolvimento: so a Fase E (save)
        _modo_teste_fase_e()
    if args.has("--teste-fase-j"):
        # atalho de desenvolvimento: so a Fase J (J1-J3)
        _modo_teste_fase_j()

## Cozinha interativa leve: modulos articulados dos assets do
## Lukas (gavetas, portas de armario/forno, pia com cuba) +
## geladeira/micro-ondas articulados + utensilios pegaveis.
func _criar_cozinha_interativa() -> void:
    _cozinha = CozinhaInterativa.new()
    _cozinha.name = "CozinhaInterativa"
    add_child(_cozinha)
    _cozinha.setup(self, _jogador, _camera)
    _cozinha.bloqueado.connect(_ao_bloqueado)
    _cozinha.utensilio_pego.connect(_ao_pegar_objeto)

## Casa interativa leve: banheiro, guarda-roupa + roupas da mae,
## escritorio (PC/luminaria), TV e objetos da mesa de centro.
func _criar_casa_interativa() -> void:
    _casa = CasaInterativa.new()
    _casa.name = "CasaInterativa"
    add_child(_casa)
    _casa.setup(self, _jogador, _camera)
    _casa.bloqueado.connect(_ao_bloqueado)
    _casa.objeto_pego.connect(_ao_pegar_objeto)
    _casa.interativo_alternado.connect(_ao_casa_alternado)

## Fase A da lista aprovada: placeholders leves (geladeira
## cheia, armarios, gato, estados da comida, cartoes do PC,
## balao de fala, celular no HUD). Sem logica nova.
func _criar_fase_a() -> void:
    _fase_a = FaseAPlaceholders.new()
    _fase_a.name = "FaseAPlaceholders"
    add_child(_fase_a)
    _fase_a.setup(self, _jogador, _camera, _modo_menu)

## Fase C da lista aprovada: rotina completa de cozinhar
## (geladeira -> bancada -> panela -> fogao/forno/micro ->
## mesa -> gato -> servir -> comer -> pia), sobre os
## placeholders da Fase A adotados pelo componente.
func _criar_rotina() -> void:
    _rotina = CozinhaRotina.new()
    _rotina.name = "CozinhaRotina"
    add_child(_rotina)
    _rotina.setup(self, _jogador, _camera)
    _rotina.aviso.connect(_avisar)
    _rotina.item_pego.connect(_ao_pegar_objeto)

## ---------- modal pausa/leitura (correcao Fase D) ----------
## Pausa e leitura do dia congelam o MUNDO (get_tree().paused
## com mae/filho/gato/componentes PAUSABLE) e bloqueiam input
## (WASD inclusive, via player.congelado_modal). Main e logica
## ficam ALWAYS p/ Esc/Enter/botoes da pausa responderem, com
## guardas explicitas em cada caminho.
func _configurar_processos_modais() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    for no in [_jogador, _filho, _gato, _cozinha, _casa,
            _fase_a, _rotina, _visita]:
        if no:
            (no as Node).process_mode = \
                Node.PROCESS_MODE_PAUSABLE
    if _logica:
        _logica.process_mode = Node.PROCESS_MODE_ALWAYS


## Fase E: guardar o celular devolve o mouse ao jogo
## (na leitura o mouse continua solto, e o modal).
func _fechar_celular() -> void:
    _celular_interativo = false
    if _fase_a:
        _fase_a.definir_celular_visivel(false)
    if not _leitura_aberta() and not (_pausa and _pausa.visible) \
            and not (_hud_nova and _hud_nova.modo_touch()):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _avisar("Celular guardado (C abre)")


func _leitura_aberta() -> bool:
    return _logica != null and _logica.ativo \
        and _logica.estado == "leitura"


func _modal_aberto() -> bool:
    # HUD nova: inventario aberto PAUSA o jogo (estilo Sims),
    # igual pausa/leitura; celular/status nao pausam
    return (_pausa != null and _pausa.visible) \
        or (_inventario != null and _inventario.visible) \
        or _leitura_aberta()


func _atualizar_congelamento_modal() -> void:
    var modal := _modal_aberto()
    if _jogador:
        # K47: na camera livre a mae fica parada onde estava
        # (WASD/mouse sao da camera, nao do corpo dela)
        _jogador.congelado_modal = modal or _cam_livre
        if modal or _cam_livre:
            _jogador.velocity = Vector3.ZERO
    get_tree().paused = modal


## N13/N14: teclas de teste/dev (1-4/0, F2-F12) so com
## modo dev EXPLICITO (--dev ou suite). Build debug sozinha
## nao libera bastidor; jogador sem flag nao ve nada disso.
func _dev_habilitado() -> bool:
    return ModoDev.explicito()


## Correcao Fase D: proximo_dia nao herda estado preso.
## Sentado/vaso/preparando/telefone/roupa/carregando/
## posicionando/inventario/menu PC/visita/cozinhando/bocejo/
## pausa: tudo limpa antes da abertura do dia seguinte.
## Comida no calor nao some: passa do ponto (custo da noite).
func limpar_estado_para_novo_dia() -> void:
    if _pausa:
        _pausa.visible = false
    if _pedidos:
        _pedidos.cancelar_ida()
    if _visita and _visita.ativo():
        _visita.cancelar()
    if _casa:
        if _casa.trabalhando():
            _casa.encerrar_trabalho()
        if _casa.menu_pc_aberto() or _casa.esta_ligado(
                "escritorio_pc"):
            _casa.sair_pc()
        _casa.cancelar_vaso()
        _casa.cancelar_troca_roupa()
        if _casa.carregando() != "" and not _casa.devolver():
            _casa.soltar_objeto_no_chao(
                Vector3(2.30, 0.50, -2.80))
    if _rotina:
        _rotina.encerrar_cozimento_noite()
        if _rotina.carregando() != "":
            _rotina.devolver()
    if _cozinha and _cozinha.carregando() != "":
        _cozinha.devolver()
    _preparando = false
    _bocejando_para_cama = false
    _telefone_ativo = false
    _telefone_geracao += 1
    Audio.cozinhando(false)
    if _posicionando != "":
        _cancelar_posicionamento(false)
    if _carregando != "":
        var p: Dictionary = _pecas[_carregando]
        p["colocada"] = false
        p["forma"].disabled = true
        (p["no"] as Node3D).visible = false
        _aplicar_overlay(_carregando, null)
        _carregando = ""
        _jogador.fator_velocidade = 1.0
    if _inventario:
        _inventario.visible = false
    _modo_inventario = false
    _jogador.inventario_aberto = false
    _sair_camera_livre()  # K47: novo dia sem camera presa
    if _sentado_em != "":
        _levantar(true)
        _restaurar_apos_sentar()
    _sentado_em = ""
    if _sentar_tween:
        _sentar_tween.kill()
        _sentar_tween = null
    _deitada_em = ""
    _levantando = false
    _deitar_geracao += 1
    _jogador.definir_deitada(false)
    _jogador.parar_animacao(false)
    _jogador.velocity = Vector3.ZERO
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    if _cobertor:
        _cobertor.visible = false
    if _cobertor_filho:
        _cobertor_filho.visible = false
    if _filho:
        _filho.encerrar_sentar()
        _filho.definir_ativo(true)
    if _gato:
        _gato.definir_ativo(true)
    _atualizar_congelamento_modal()


## ---------- acoes novas (polimento 2026-12-26) ----------
## Mae livre p/ gesto de evento: nao deitada/sentada/preparando,
## nao no telefone, nao bocejando p/ cama, nao pensando na roupa.
func _mae_livre_para_acao() -> bool:
    if _deitada_em != "" or _sentado_em != "" or _preparando \
            or _telefone_ativo or _bocejando_para_cama:
        return false
    if _casa and _casa.trocando_roupa():
        return false
    return _jogador.animacao_atual() not in [&"sentar",
        &"sentar_transicao", &"deitar", &"deitar_transicao",
        &"levantar_transicao", &"preparar_bebida",
        &"falar_telefone", &"pensando", &"bocejo"]

## Correcoes B/C: o que esta na mao dela agora (rotulo), ou "".
## Controle, utensilio e item da rotina ocupam as maos igual
## movel carregado/fantasma posicionando: nada de abrir o
## inventario nem pegar outra coisa por cima.
func _item_na_mao() -> String:
    if _logica and _logica.no_colo():
        return "o filho no colo"
    if _rotina and _rotina.carregando() != "":
        return String(_rotina.item(
            _rotina.carregando())["rotulo"])
    if _cozinha and _cozinha.carregando() != "":
        return _cozinha.rotulo_utensilio(_cozinha.carregando())
    if _casa and _casa.carregando() != "":
        return _casa.rotulo_objeto(_casa.carregando())
    # K4: brinquedo na mao dela tambem ocupa as maos
    if _fase_a and _fase_a.brinquedos_roupa() \
            and _fase_a.brinquedos_roupa() \
                .mae_com_brinquedo() != "":
        return "um brinquedo"
    if _carregando != "":
        return String(_pecas[_carregando]["nome"]).to_lower()
    if _posicionando != "":
        return String(_pecas[_posicionando]["nome"]).to_lower()
    return ""

## Estado ocupado que impede abrir o inventario / pegar movel
## (sentada, deitada, vaso, preparando, telefone, roupa,
## bocejo). "" = livre. O aviso usa o texto direto.
func _motivo_mae_ocupada() -> String:
    if _deitada_em != "":
        return "ela está deitada — levanta primeiro (E)"
    if _sentado_em != "":
        return "ela está sentada — levanta primeiro (E)"
    if _casa and _casa.usando_vaso():
        return "ela está no vaso — termina primeiro (E levanta)"
    if _preparando:
        return "ela está preparando bebida — para primeiro (E)"
    if _telefone_ativo:
        return "ela está no telefone — espera a ligação acabar"
    if _casa and _casa.trocando_roupa():
        return "ela está pensando na roupa — espera ela escolher"
    if _bocejando_para_cama:
        return "ela está bocejando pra cama — mover cancela, " \
            + "ou espera ela deitar"
    return ""

## Por que o inventario nao abre agora (maos ocupadas ou
## estado ocupado), ou "" se pode abrir (Correcao B1).
func _motivo_nao_abrir_inventario() -> String:
    var na_mao := _item_na_mao()
    if na_mao != "":
        return "Mãos ocupadas com %s — pouse ou devolva (F) " \
            % na_mao + "antes de abrir o inventário"
    var ocupada := _motivo_mae_ocupada()
    if ocupada != "":
        return "Inventário não abre agora: %s" % ocupada
    return ""

## Ativar o modo inventario cancela o bocejo pra cama
## (Correcao B2): bocejo pendurado nao pode deitar ela com a
## lista aberta. O caminho do jogador (I/papel) ja recusa
## abrir bocejando com aviso (B1); isto e a rede de seguranca
## de qualquer outro caminho que ative o modo.
func _cancelar_bocejo() -> void:
    if _bocejando_para_cama:
        _jogador.parar_animacao()  # sinal limpa a flag, sem deitar

## Pegar utensilio/objeto (sinais da cozinha/casa) e movel leve
## (_pegar): ela agacha e recolhe (Gathering_Objects aparado).
## Mover cancela o gesto e ela ja sai carregando.
func _ao_pegar_objeto(_id: String) -> void:
    if _mae_livre_para_acao():
        _jogador.tocar_animacao(&"pegar_objetos")

## Filho baguncou (birra hoje; evento de bagunca depois): pose
## de "nao" com mao na cintura -- SO com ela na frente dele
## (K21: repreensao e presenca; de costas/de longe nao
## dispara nem registra). Ocupada/deitada, o evento passa.
func _ao_filho_baguncou(motivo: String) -> void:
    filho_baguncou.emit(motivo)
    if not _mae_livre_para_acao():
        return
    var registro: Dictionary = _filho.registrar_repreensao()
    if not registro["registrou"]:
        _avisar("O filho bagunçou — de longe/de costas o "
            + "“não” não registra; chega na frente dele")
        return
    if _jogador.tocar_animacao(&"nao_filho"):
        _jogador.set_expressao(&"brava_contida")
        _avisar("O filho bagunçou — “não!”%s" % (
            " (demais: ele se afastou bravo)"
            if registro["excesso"] else ""))

## Telefone tocou (tecla de teste 2 e API de evento da logica):
## toca o som e a mae atende com falar_telefone pelo tempo da
## ligacao; mover/E cancela e ela volta. Sentada levanta p/
## atender; deitada, bocejando p/ cama ou pensando na roupa, o
## telefone toca e ela nao atende (retorna false).
func telefone_tocando(duracao := 8.0) -> bool:
    if _modal_aberto():
        return false  # pausa/leitura: nada age atras do painel
    Audio.telefone()
    telefone_tocou.emit()
    if _deitada_em != "" or _bocejando_para_cama \
            or (_casa and (_casa.trocando_roupa()
            or _casa.usando_vaso())):
        _avisar("Telefone tocando! (ela não atendeu)")
        return false
    if _sentado_em != "":
        _levantar(true)
    if _preparando:
        _jogador.parar_animacao()
    if not _jogador.tocar_animacao(&"falar_telefone"):
        _avisar("Telefone tocando!")
        return false
    _telefone_ativo = true
    _telefone_geracao += 1
    _avisar("Telefone tocando! Ela atendeu…")
    _encerrar_ligacao(duracao, _telefone_geracao)
    return true

func _encerrar_ligacao(duracao: float, geracao: int) -> void:
    await get_tree().create_timer(duracao, false).timeout
    if geracao == _telefone_geracao and _telefone_ativo \
            and _jogador.animacao_atual() == &"falar_telefone":
        _jogador.parar_animacao(false)

## Ir dormir: boceja (Yawn aparado) e so entao deita. Mover
## cancela o bocejo e ela nao deita. A exaustao sobe p/ cansada
## e zera ao levantar.
func _ir_dormir() -> void:
    if _modal_aberto():
        return
    if _deitada_em != "" or _bocejando_para_cama:
        return
    if _sentado_em != "" or _preparando or _telefone_ativo \
            or (_casa and (_casa.usando_vaso()
            or _casa.trocando_roupa())):
        _avisar("Agora não dá pra deitar — termina o que "
            + "está fazendo primeiro")
        return
    if not _pecas["cama_casal"]["colocada"] \
            or _carregando == "cama_casal" \
            or _posicionando == "cama_casal":
        _avisar("A cama não está no lugar pra deitar")
        return
    var na_mao := _item_na_mao()
    if na_mao != "":
        _avisar("Mãos ocupadas com %s — pouse ou devolva (F) "
            % na_mao + "antes de deitar")
        return
    _jogador.set_exaustao(maxf(_jogador.nivel_exaustao, 0.55))
    if _jogador.tocar_animacao(&"bocejo"):
        _bocejando_para_cama = true
        _avisar("Bocejando… hora de dormir")
    else:
        _deitar()

## Cancelamento por mover/E ou por outra acao tomar o lugar
## (player emite animacao_cancelada na substituicao): limpa
## o estado de quem agendou, sem disparar a sequencia (bocejo
## cancelado nao deita; telefone substituido encerra).
## Sentar substituido (ex.: gesto do G com ela sentada ou
## trabalhando no PC) restaura o estado na hora -- sem isto
## _sentado_em/_trabalhando ficavam presos com a capsula
## desligada e a gravidade derrubava ela pelo movel/chao
## (soft-lock do fechamento B). No vaso _sentado_em == "" e
## quem restaura e a casa_interativa (descarga inclusa).
func _ao_animacao_cancelada(nome: StringName) -> void:
    if nome in [&"sentar", &"sentar_transicao"]:
        _restaurar_apos_sentar()
    # Ressalva Fase D: trabalhando em pe (sem cadeira), gesto
    # substituindo a acao encerra o trabalho -- sem isto
    # _trabalhando ficava preso com ela gesticulando/andando
    if _casa and _casa.trabalhando() and _sentado_em == "":
        _casa.encerrar_trabalho()
        _avisar("Parou de trabalhar — E no PC abre o menu")
    if nome == &"falar_telefone":
        _telefone_ativo = false
        _telefone_geracao += 1
    if nome == &"bocejo":
        _bocejando_para_cama = false
    if nome == &"preparar_bebida" and _preparando:
        _preparando = false
    if nome == &"nao_filho":
        _jogador.set_expressao_por_exaustao(
            _jogador.nivel_exaustao)

func _ao_casa_alternado(id: String, _ligado: bool) -> void:
    if id == "guarda_roupa_roupas":
        _avisar("Roupa da mãe: %s" % _jogador.roupa_atual())

func _ao_bloqueado(rotulo: String) -> void:
    _avisar("Afaste-se um pouco — %s precisa de espaço para abrir"
        % rotulo)

func _material_brilho(cor: Color, emissao: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = cor
    m.emission_enabled = true
    m.emission = emissao
    m.emission_energy_multiplier = 0.7
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.no_depth_test = false
    return m

## Primeira interacao fecha o painel de ajuda se estiver
## aberto (H mostra/esconde de novo quando quiser).
func _ao_alternar_visao(terceira_pessoa: bool) -> void:
    _avisar("Terceira pessoa — V volta pra primeira" if terceira_pessoa
        else "Primeira pessoa — V vai pra terceira")

func _registrar_interacao() -> void:
    if not _interagiu:
        _interagiu = true
        if _hud_nova:
            _hud_nova.definir_ajuda_visivel(false)

## G2: raycast da mira so quando a camera/mae se move ou a
## cada 50 ms (porta abrindo, filho cruzando o raio). Chamada
## direta de _atualizar_mira (testes/input) continua imediata.
func _mira_sob_demanda(delta: float) -> void:
    _tempo_mira += delta
    var pos: Vector3 = _camera.global_position
    var dir: Vector3 = -_camera.global_transform.basis.z
    if _tempo_mira >= 0.05 \
            or pos.distance_squared_to(_mira_cam_pos) > 0.000004 \
            or dir.dot(_mira_cam_dir) < 0.999999:
        _tempo_mira = 0.0
        _mira_cam_pos = pos
        _mira_cam_dir = dir
        _atualizar_mira()


func _process(delta: float) -> void:
    if _modo_menu:
        return
    # K47: CTRL segurado = status rapido (soltar esconde);
    # poll porque segurar/soltar nao e acao de tecla comum.
    # Main e ALWAYS: funciona com a lista pausada tambem,
    # mas nao atras de pausa/leitura (painel por cima).
    var ctrl := (Input.is_physical_key_pressed(KEY_CTRL)
        or Input.is_key_pressed(KEY_CTRL)) \
        and not (_pausa and _pausa.visible) \
        and not _leitura_aberta()
    if ctrl != _status_ctrl:
        _status_ctrl = ctrl
        if _hud_nova:
            _hud_nova.definir_status_ctrl(ctrl)
    if _cam_livre:
        # navegar a camera livre nao move movel nenhum:
        # so o gesto explicito (E pegar / confirmar) move
        _mover_camera_livre(delta)
        var modelo := _jogador.get_node_or_null("Modelo") \
            as Node3D
        if modelo:
            modelo.visible = true  # ela fica visivel parada
    if _modal_aberto():
        return
    _tempo_comodo += delta
    if _tempo_comodo >= 0.1:
        _tempo_comodo = 0.0
        _atualizar_comodo_atual()
    if _posicionando != "":
        _seguir_fantasma()
    elif _rotina and _rotina.carregando() != "":
        _rotina.atualizar_fantasma()
        # mira continua viva com item na mao: mirar a panela
        # (colocar comida) ou o prato (servir) troca o prompt/E
        _atualizar_mira()
    elif _cozinha and _cozinha.carregando() != "":
        _cozinha.atualizar_fantasma()
        # mira viva com utensilio na mao: mirar a folha de um
        # articulado troca o prompt/E p/ abrir-fechar a folha
        # (Correcao C5, mesma regra da rotina/casa)
        _atualizar_mira()
    elif _casa and _casa.carregando() != "":
        _casa.atualizar_fantasma()
        # mira continua viva com objeto na mao: com o controle,
        # mirar a TV troca o prompt/E p/ ligar-desligar (Fase B2)
        _atualizar_mira()
    elif _carregando != "":
        _seguir_carregada()
    elif not _inventario.visible:
        _mira_sob_demanda(delta)
    # indicador do modo inventario (Correcao B6): aviso
    # temporario expirou, o prompt volta com o 📋 na frente
    if _modo_inventario and not _inventario.visible \
            and Time.get_ticks_msec() / 1000.0 >= _aviso_ate \
            and _prompt and not _prompt.text.begins_with("📋"):
        _atualizar_prompt()

## Correcao C5 (regra registrada): com item na mao, E/clique
## mirando a FOLHA de um articulado/porta abre-fecha a folha
## e o item continua na mao -- nunca pousa o fantasma por
## engano. Excecao: fantasma da rotina apontando pra DENTRO
## daquele aparelho (devolver comida na geladeira, por no
## micro/forno) coloca/devolve, como o prompt diz. Vaso,
## roupa e PC com item na mao recusam com aviso (maos
## ocupadas), sem pousar nada.
func _rotina_fantasma_no_aparelho(id_cozinha: String) -> bool:
    # fantasma apontando pra dentro do aparelho, valido ou
    # recusado (metal no micro, micro ocupado): E e da rotina
    # (coloca ou recusa com motivo), nao da folha. Mirar a
    # folha com o fantasma fora do aparelho abre/fecha.
    if not _rotina or _rotina.carregando() == "":
        return false
    var prefixos := {
        "geladeira": "geladeira:", "freezer": "geladeira:",
        "armario_baixo": "armario_baixo:",
        "armario_alto": "armario_alto:",
        "microondas": "microondas:", "forno": "fogao_forno:",
    }
    var prefixo: String = prefixos.get(
        _rotina.fantasma_local(), "")
    return prefixo != "" and id_cozinha.begins_with(prefixo)

func _interagir_folha_com_item() -> bool:
    if _carregando != "" or _posicionando != "" \
            or _item_na_mao() == "":
        return false
    if _mirada.begins_with("cozinha:"):
        var id_cozinha := _mirada.trim_prefix("cozinha:")
        if _rotina_fantasma_no_aparelho(id_cozinha):
            return false
        _cozinha.alternar(id_cozinha)
        _atualizar_prompt()
        return true
    if _mirada.begins_with("porta:"):
        _alternar_porta(_mirada.trim_prefix("porta:"))
        _atualizar_prompt()
        return true
    if _mirada.begins_with("interruptor:"):
        _alternar_luz(_mirada.trim_prefix("interruptor:"))
        _atualizar_prompt()
        return true
    if _mirada.begins_with("casa:"):
        var id_casa := _mirada.trim_prefix("casa:")
        if id_casa == "sala_tv":
            return false  # controle na mao: branch da TV decide
        if id_casa in ["guarda_roupa_roupas",
                "banheiro_tampa_vaso", "escritorio_pc"]:
            _avisar("Mãos ocupadas com %s — pouse ou devolva "
                % _item_na_mao() + "(F) antes")
            return true
        _casa.alternar(id_casa)
        _atualizar_prompt()
        return true
    return false

## Prompt da folha/porta com item na mao (mesma regra do
## _interagir_folha_com_item); "" se nao e esse caso.
func _prompt_folha_com_item() -> String:
    if _carregando != "" or _posicionando != "" \
            or _item_na_mao() == "":
        return ""
    var texto := ""
    if _mirada.begins_with("cozinha:"):
        var id_cozinha := _mirada.trim_prefix("cozinha:")
        if _rotina_fantasma_no_aparelho(id_cozinha):
            return ""
        texto = _cozinha.prompt_articulado(id_cozinha)
        if id_cozinha.begins_with("microondas:") \
                and _cafe_pronto_no_micro():
            texto += " · café pronto dentro"
    elif _mirada.begins_with("porta:"):
        var porta: Dictionary = _portas[
            _mirada.trim_prefix("porta:")]
        texto = "E — %s %s" % [
            "fechar" if porta["aberta"] else "abrir",
            porta["nome"].to_lower()]
    elif _mirada.begins_with("interruptor:"):
        var comodo := _mirada.trim_prefix("interruptor:")
        texto = "E — %s luz %s" % [
            "apagar" if _luz_acesa[comodo] else "acender",
            NOMES_COMODOS[comodo]]
    elif _mirada.begins_with("casa:"):
        var id_casa := _mirada.trim_prefix("casa:")
        if id_casa == "sala_tv":
            return ""
        if id_casa in ["guarda_roupa_roupas",
                "banheiro_tampa_vaso", "escritorio_pc"]:
            return "Mãos ocupadas com %s — pouse ou devolva " \
                % _item_na_mao() + "(F) antes"
        texto = _casa.prompt_interativo(id_casa)
    if texto == "":
        return ""
    return texto + " · %s continua na mão" % _item_na_mao()

## Mouse capturado no jogo; na suite headless ele nunca
## captura, entao o clique de verdade do teste passa igual
## ao E (mesma excecao do branch de teclado).
func _mouse_capturado_ou_teste() -> bool:
    return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
        or OS.get_cmdline_user_args().has("--teste-interacao") \
        or OS.get_cmdline_user_args().has("--validar") \
        or OS.get_cmdline_user_args().has("--teste-ajuste2") \
        or OS.get_cmdline_user_args().has("--teste-ajuste4") \
        or OS.get_cmdline_user_args().has("--teste-ajuste5") \
        or OS.get_cmdline_user_args().has("--teste-correcoes") \
        or OS.get_cmdline_user_args().has("--teste-fase-c") \
        or OS.get_cmdline_user_args().has("--teste-fase-e") \
        or OS.get_cmdline_user_args().has("--teste-k46") \
        or OS.get_cmdline_user_args().has("--teste-k45") \
        or OS.get_cmdline_user_args().has("--teste-k47")

## K47: Ctrl+tecla nao dispara atalho nenhum do jogo
## (Ctrl e so o status rapido segurado; nao ha combo com
## Ctrl no jogo, entao engolir evita Ctrl+I/E/V vazarem).
## Na camera livre, teclas da rotina (T/Y/B/N/P/M/X/O/G/V/
## L/C/J) tambem nao vazam: arrumar movel nao chama filho,
## nao abre celular, nao troca visao -- I sai e volta tudo.
func _input(event: InputEvent) -> void:
    if _modo_menu:
        return
    if event is InputEventKey and event.pressed \
            and not event.echo:
        var tecla := event as InputEventKey
        if tecla.ctrl_pressed \
                and tecla.keycode != KEY_CTRL \
                and tecla.physical_keycode != KEY_CTRL:
            get_viewport().set_input_as_handled()
        elif _cam_livre and _inventario \
                and not _inventario.visible \
                and tecla.keycode in [KEY_T, KEY_Y, KEY_B,
                    KEY_N, KEY_P, KEY_M, KEY_X, KEY_O,
                    KEY_G, KEY_V, KEY_L, KEY_C, KEY_J]:
            get_viewport().set_input_as_handled()
        elif tecla.keycode == KEY_F11 \
                and not _dev_habilitado():
            # N13: F11 do jogador e tela cheia de verdade
            # (o A/B de fundo so existe no modo dev)
            var modo := DisplayServer.window_get_mode()
            DisplayServer.window_set_mode(
                DisplayServer.WINDOW_MODE_WINDOWED
                if modo == DisplayServer.WINDOW_MODE_FULLSCREEN
                else DisplayServer.WINDOW_MODE_FULLSCREEN)
            get_viewport().set_input_as_handled()
        elif not tecla.has_meta("injetada"):
            _retorno_atalho_antigo(tecla.keycode)


## N10: atalho antigo continua valendo, mas o primeiro uso
## diz o que aconteceu (e lembra que mora na roda de acoes,
## com nome). Depois disso, silencio -- quem ja sabe, sabe.
const ATALHOS_ANTIGOS := {
    KEY_Y: "Y — você chamou seu filho",
    KEY_B: "B — dar objeto pro seu filho",
    KEY_N: "N — você repreendeu seu filho",
    KEY_P: "P — você elogiou seu filho",
    KEY_M: "M — dançar junto",
    KEY_X: "X — foto no celular",
    KEY_O: "O — álbum de fotos",
    KEY_G: "G — gesto (trabalhando, para de trabalhar)",
    KEY_J: "J — comer a porção dela",
    KEY_L: "L — luz do cômodo",
    KEY_R: "R — trocar a roupa dele",
}

func _retorno_atalho_antigo(codigo: int) -> void:
    if codigo not in ATALHOS_ANTIGOS:
        return
    if (_pausa and _pausa.visible) or _leitura_aberta() \
            or _cam_livre:
        return
    var cfg := ConfigFile.new()
    cfg.load("user://hud.cfg")
    var chave := "tecla_%d" % codigo
    if bool(cfg.get_value("atalhos_usados", chave, false)):
        return
    cfg.set_value("atalhos_usados", chave, true)
    cfg.save("user://hud.cfg")
    _avisar(String(ATALHOS_ANTIGOS[codigo])
        + " (atalho — também tá na roda de ações)")


func _unhandled_input(event: InputEvent) -> void:
    if _modo_menu:
        return
    # K47: mouse olha na camera livre (lista fechada e mouse
    # capturado; com a lista aberta o mouse clica nos slots
    # e WASD navega). A mae nao gira: congelada no modal.
    if _cam_livre and event is InputEventMouseMotion \
            and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
            and _inventario and not _inventario.visible \
            and not (_pausa and _pausa.visible):
        var mov := (event as InputEventMouseMotion).relative
        _livre_yaw -= mov.x * 0.0022
        _livre_pitch = clampf(_livre_pitch - mov.y * 0.0022,
            deg_to_rad(-75.0), deg_to_rad(75.0))
        _aplicar_camera_livre()
        return
    if _leitura_aberta():
        # leitura modal: mundo/E/mouse nao agem atras do painel.
        # So fechar pausa/inventario (Enter da logica espera os
        # dois fechados) e abrir/fechar a pausa por cima.
        if event is InputEventKey and event.pressed \
                and not event.echo:
            if event.is_action_pressed("ui_cancel"):
                if _inventario.visible:
                    _fechar_inventario()
                elif _fase_a and _fase_a.celular_visivel():
                    _celular_interativo = false
                    _fase_a.definir_celular_visivel(false)
                else:
                    _alternar_pausa()
            elif event.is_action_pressed("inventario") \
                    and _inventario.visible:
                _fechar_inventario()
            elif event.is_action_pressed("celular") and _fase_a:
                # Fase E: salvar/carregar tambem na leitura
                _celular_interativo = _fase_a.alternar_celular()
                if _save:
                    _save.atualizar_status()
        return
    if event is InputEventKey and event.pressed and not event.echo \
            and event.is_action_pressed("ui_cancel") \
            and not _inventario.visible and _posicionando == "":
        if _pedidos and _pedidos.ui_aberta():
            _pedidos.fechar_ui()
        elif _fase_a and _fase_a.celular_visivel():
            _fechar_celular()
        elif _hud_nova and _hud_nova.status_visivel():
            _hud_nova.definir_status_visivel(false)
        elif _hud_nova and _hud_nova.ajuda_visivel():
            _hud_nova.definir_ajuda_visivel(false)
        else:
            _alternar_pausa()
        return
    if _pausa and _pausa.visible:
        return
    if _casa and _casa.menu_pc_aberto():
        # menu do PC aberto: so os botoes (e Esc = Sair)
        if event is InputEventKey and event.pressed \
                and not event.echo \
                and event.is_action_pressed("ui_cancel"):
            _casa.sair_pc()
        return
    # Ajuste 1: H abre/fecha o guia mesmo sem mouse
    # capturado (touch/teclado); so nao fura pausa,
    # inventario nem menu do PC (guardas acima).
    if event is InputEventKey and event.pressed \
            and not event.echo \
            and event.is_action_pressed("ajuda") \
            and not _inventario.visible:
        if _hud_nova:
            _hud_nova.definir_ajuda_visivel(
                not _hud_nova.ajuda_visivel())
        return
    if event is InputEventMouseButton and event.pressed:
        if _cam_livre and _inventario \
                and not _inventario.visible \
                and event.button_index in [
                    MOUSE_BUTTON_WHEEL_UP,
                    MOUSE_BUTTON_WHEEL_DOWN]:
            # K47: roda sobe/desce a camera livre
            var passo := 0.15 if event.button_index \
                == MOUSE_BUTTON_WHEEL_UP else -0.15
            _camera_livre_no.global_position.y = clampf(
                _camera_livre_no.global_position.y + passo,
                0.35, 2.55)
            return
        if _celular_interativo and _fase_a \
                and _fase_a.celular_visivel() \
                and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
                and event.button_index == MOUSE_BUTTON_LEFT:
            _fechar_celular()
            return
        # clique esquerdo = E com item na mao (Correcao B5):
        # controle mirando a TV alterna igual ao E, folha com
        # item na mao abre-fecha sem pousar (C5)
        if event.button_index == MOUSE_BUTTON_LEFT \
                and _mouse_capturado_ou_teste() \
                and _casa and _casa.carregando() == "controle_sala" \
                and _mirada == "casa:sala_tv":
            _casa.alternar("sala_tv")
            _atualizar_prompt()
        elif event.button_index == MOUSE_BUTTON_LEFT \
                and _mouse_capturado_ou_teste() \
                and _interagir_folha_com_item():
            pass
        elif _rotina and _rotina.copo_pronto_na_mao() \
                and _mirada not in ["rotina:caixa_cafe",
                    "rotina:pote_acucar"] \
                and event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            _beber_cafe()
        elif _rotina and _rotina.carregando() != "" \
                and event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            if not _rotina.interagir_carregando(_mirada):
                _avisar(_rotina.ultimo_motivo())
        elif _cozinha and _cozinha.carregando() != "" \
                and event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            if not _cozinha.colocar():
                _avisar("Aqui não cabe — procure um lugar verde")
        elif _casa and _casa.carregando() != "" \
                and event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            if not _casa.colocar():
                _avisar("Aqui não cabe — procure um lugar verde")
        elif _posicionando != "" and event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            _confirmar_posicionamento()
        elif _posicionando != "" and event.button_index == MOUSE_BUTTON_RIGHT:
            _cancelar_posicionamento(true)
        elif event.button_index == MOUSE_BUTTON_LEFT \
                and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
                and not _painel_hud_aberto() \
                and _hud_nova and _hud_nova.get("_controles"):
            # clique esquerdo = botao unico de acao, igual
            # ao E/toque/X: confirma o que a mira mostra
            _hud_nova._controles.confirmar_acao()
        return
    if not (event is InputEventKey and event.pressed and not event.echo):
        return
    if _inventario.visible:
        if event.is_action_pressed("ui_cancel") \
                or event.is_action_pressed("inventario"):
            _fechar_inventario()
        return
    if _fase_a and _fase_a.celular_visivel() \
            and event.is_action_pressed("celular"):
        _fechar_celular()
        return
    if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
            and not _dispositivo_sem_mouse() \
            and not OS.get_cmdline_user_args().has(
                "--teste-interacao") \
            and not OS.get_cmdline_user_args().has(
                "--validar") \
            and not OS.get_cmdline_user_args().has(
                "--teste-ajuste2") \
            and not OS.get_cmdline_user_args().has(
                "--teste-ajuste4") \
            and not OS.get_cmdline_user_args().has(
                "--teste-ajuste5") \
            and not OS.get_cmdline_user_args().has(
                "--teste-fase-c") \
            and not OS.get_cmdline_user_args().has(
                "--teste-correcoes") \
            and not OS.get_cmdline_user_args().has(
                "--teste-fase-d") \
            and not OS.get_cmdline_user_args().has(
                "--teste-fase-e") \
            and not OS.get_cmdline_user_args().has(
                "--teste-k46") \
            and not OS.get_cmdline_user_args().has(
                "--teste-k45") \
            and not OS.get_cmdline_user_args().has(
                "--teste-k47"):
        # suite headless: mouse_mode nunca captura; o E de
        # verdade do TESTE_BANHEIRO_ACESSO precisa passar
        return
    if event.is_action_pressed("interagir"):
        _registrar_interacao()  # caixa inicial some ja na 1a tentativa
        if _cam_livre and _posicionando == "" \
                and not _mirada.begins_with("peca:"):
            # K47: arrumando, E nao abre porta/geladeira nem
            # pega item da rotina de longe -- so movel. Sair
            # do modo (I) volta o E normal na hora.
            if _mirada != "":
                _avisar("📋 Câmera livre: E só pega móvel — "
                    + "mire o corpo do móvel · I sai do modo")
        elif _deitada_em != "":
            if not _levantando:
                _levantar_da_cama()
        elif _sentado_em != "" and _casa \
                and _casa.carregando() == "controle_sala" \
                and _mirada == "casa:sala_tv":
            # Correcao B6: sentada com o controle, E mirando a
            # TV alterna sem levantar (prompt diz; mover/E fora
            # da TV levanta)
            _casa.alternar("sala_tv")
            _atualizar_prompt()
        elif _sentado_em != "" and _mirada == "objeto:controle_sala" \
                and _item_na_mao() == "":
            # pegar o controle da mesa de centro sem levantar
            _casa.pegar("controle_sala")
            _atualizar_prompt()
        elif _sentado_em == "cadeira_escritorio" and _casa \
                and _mirada == "casa:escritorio_pc" \
                and not _casa.trabalhando():
            # K43: sentada na cadeira do escritorio, E no PC
            # liga/abre o menu sem levantar (mesmo gesto de
            # alcancar mouse/teclado); trabalhando, E levanta
            # pelo branch generico abaixo. Maos ocupadas
            # recusam igual em pe, sem pousar nada.
            if _item_na_mao() != "":
                _avisar("Mãos ocupadas com %s — pouse ou devolva "
                    % _item_na_mao() + "(F) antes")
            else:
                _jogador.alcancar_pc()
                _casa.alternar("escritorio_pc")
            _atualizar_prompt()
        elif _sentado_em != "":
            _levantar()
        elif _preparando:
            _jogador.parar_animacao()
        elif _casa and _casa.usando_vaso():
            # sentada no vaso: E levanta e da descarga, sem
            # depender de mirar a tampa de novo
            _casa.alternar("banheiro_tampa_vaso")
            _atualizar_prompt()
        elif _interagir_folha_com_item():
            pass  # folha abre-fecha, item continua na mao (C5)
        elif _rotina and _rotina.copo_pronto_na_mao() \
                and _mirada not in ["rotina:caixa_cafe",
                    "rotina:pote_acucar"]:
            _beber_cafe()  # Ajuste 4: E bebe o cafe pronto
        elif _rotina and _rotina.carregando() != "":
            if not _rotina.interagir_carregando(_mirada):
                _avisar(_rotina.ultimo_motivo())
        elif _cozinha and _cozinha.carregando() != "":
            if not _cozinha.colocar():
                _avisar("Aqui não cabe — procure um lugar verde")
        elif _casa and _casa.carregando() == "controle_sala" \
                and _mirada == "casa:sala_tv":
            # Fase B2: controle na mao mirando a TV, E alterna a
            # TV em vez de tentar pousar o controle nela
            _casa.alternar("sala_tv")
            _atualizar_prompt()
        elif _casa and _casa.carregando() != "":
            if not _casa.colocar():
                _avisar("Aqui não cabe — procure um lugar verde")
        elif _posicionando != "":
            _confirmar_posicionamento()
        elif _carregando != "":
            _tentar_soltar()
        elif _pedidos and _mirada.begins_with("pedido:"):
            _pedidos.interagir(_mirada.trim_prefix("pedido:"))
            _atualizar_prompt()
        elif _pedidos and _mirada == "" \
                and _pedidos.prompt_proximidade() != "":
            _pedidos.trocar_roupa_filho()
            _atualizar_prompt()
        elif _mirada.begins_with("peca:"):
            var id_peca := _mirada.trim_prefix("peca:")
            if _modo_inventario and _cam_livre:
                # K47: pegar vira fantasma na mira livre, com
                # o lugar original guardado -- sem confirmar,
                # Esc/I devolvem a peca exatamente onde estava
                _pegar_livre(id_peca)
            elif _modo_inventario:
                # arrumando a casa: E pega a peca mesmo perto do
                # assento/cama (sentar/deitar e fora do modo)
                _pegar(id_peca)
            elif _cama_perto(id_peca):
                _ir_dormir()
            elif _assento_perto(id_peca):
                _sentar(id_peca)
            else:
                _avisar("%s — aperte I (modo inventário) "
                    % _pecas[id_peca]["nome"]
                    + "para pegar/mover o móvel")
        elif _mirada.begins_with("cozinha:"):
            _cozinha.alternar(_mirada.trim_prefix("cozinha:"))
        elif _mirada.begins_with("utensilio:"):
            _cozinha.pegar(_mirada.trim_prefix("utensilio:"))
        elif _mirada == "rotina:prato_mae" and _rotina \
                and ComandoComer.avaliar(
                    ComandoComer.estado_de(
                        _rotina, self))["acao"] \
                    == "sentar_e_comer":
            # Comando de comer (pedido do Lukas): E no prato
            # dela servido senta e come; sem poder, cai no
            # fluxo de hoje (E pega o prato)
            var r_comer := ComandoComer.executar(
                ComandoComer.estado_de(_rotina, self),
                _sentar)
            _avisar(r_comer["motivo"])
            _atualizar_prompt()
        elif _mirada.begins_with("rotina:"):
            if not _rotina.interagir(
                    _mirada.trim_prefix("rotina:")):
                _avisar(_rotina.ultimo_motivo())
        elif _mirada.begins_with("casa:"):
            var id_casa := _mirada.trim_prefix("casa:")
            if id_casa == "sala_tv" \
                    and _casa.carregando() != "controle_sala":
                # Fase B2: sem controle na mao, E na TV nao liga
                _avisar("TV — pegue o controle remoto "
                    + "(mesa de centro) para ligar/desligar")
            elif _casa.alternar(id_casa) \
                    and id_casa == "guarda_roupa_roupas" \
                    and _casa.trocando_roupa():
                _avisar("Ela pensa… qual roupa hoje?")
            elif id_casa == "banheiro_tampa_vaso" \
                    and _casa.usando_vaso():
                _avisar("Usando o vaso… E levanta e dá descarga")
            _atualizar_prompt()
        elif _mirada.begins_with("objeto:"):
            _casa.pegar(_mirada.trim_prefix("objeto:"))
        elif _mirada.begins_with("porta:"):
            _alternar_porta(_mirada.trim_prefix("porta:"))
        elif _mirada.begins_with("interruptor:"):
            _alternar_luz(_mirada.trim_prefix("interruptor:"))
        elif _mirada == "papel":
            _abrir_inventario(true)
        elif _mirada.begins_with("fixo:Bancada") and _perto_bancada():
            _avisar(_guia_cafe())
    elif event.is_action_pressed("devolver"):
        if _posicionando == "" and _logica \
                and _logica._banheiro \
                and _logica._banheiro.rotina_atual() != "" \
                and not (_rotina and _rotina.carregando() != "") \
                and not (_cozinha
                    and _cozinha.carregando() != "") \
                and not (_casa and _casa.carregando() != "") \
                and _carregando == "":
            # L7-7: F desiste da rotina do banheiro (sem
            # punicao dura; sair molhada le como ja lia)
            _logica._banheiro.cancelar_rotina_jogador()
        elif _posicionando != "":
            _devolver_posicionando()
        elif _rotina and _rotina.carregando() != "":
            _rotina.devolver()
        elif _rotina and _mirada in ["rotina:panela_guardada",
                "rotina:forma_guardada",
                "rotina:tigela_guardada"]:
            # Lista 6 C3: F tira forma/tigela igual a panela
            if not _rotina.tirar_do_recipiente(
                    _mirada.trim_prefix("rotina:")) \
                    and _rotina.ultimo_motivo() != "":
                _avisar(_rotina.ultimo_motivo())
        elif _cozinha and _cozinha.carregando() != "":
            _cozinha.devolver()
        elif _casa and _casa.carregando() != "":
            # Vassoura volta pro canto dela, nao pra mesa de
            # centro: F guarda direto, sem gate da mesa.
            if _casa.carregando() == "vassoura":
                _casa.devolver()
            # Correcao B3: F devolve pra mesa de centro; sem a
            # mesa colocada, aviso e o objeto fica na mao
            elif not _pecas["mesa_centro"]["colocada"]:
                _avisar("A mesa de centro não está na sala — "
                    + "%s continua na mão (coloque a mesa "
                    % _item_na_mao() + "pelo inventário)")
            else:
                _casa.devolver()
        elif _carregando != "":
            _devolver(_carregando)
        elif _mirada.begins_with("peca:"):
            if _modo_inventario:
                _devolver(_mirada.trim_prefix("peca:"))
            else:
                _avisar("Devolver móvel: aperte I "
                    + "(modo inventário) primeiro")
    elif event.is_action_pressed("girar_direita"):
        if _rotina and _rotina.carregando() != "":
            _rotina.girar(-deg_to_rad(15.0))
        elif _cozinha and _cozinha.carregando() != "":
            _cozinha.girar(-deg_to_rad(15.0))
        elif _casa and _casa.carregando() != "":
            _casa.girar(-deg_to_rad(15.0))
        elif _posicionando != "" or _carregando != "":
            _yaw -= deg_to_rad(15.0)
    elif event.is_action_pressed("girar_esquerda"):
        if _rotina and _rotina.carregando() != "":
            _rotina.girar(deg_to_rad(15.0))
        elif _cozinha and _cozinha.carregando() != "":
            _cozinha.girar(deg_to_rad(15.0))
        elif _casa and _casa.carregando() != "":
            _casa.girar(deg_to_rad(15.0))
        elif _posicionando != "" or _carregando != "":
            _yaw += deg_to_rad(15.0)
    elif event.is_action_pressed("inventario"):
        if _posicionando != "":
            # K47: I sai do modo mesmo com fantasma na mira,
            # sem confirmar: peca pegada volta ao lugar
            # original, peca da lista volta pra lista
            _desativar_modo_inventario()
        elif _carregando != "":
            _avisar("Mãos ocupadas com %s — solte (E) ou "
                % _item_na_mao()
                + "devolva (F) antes de abrir o inventário")
        elif _modo_inventario and not _inventario.visible:
            # lista ja fechada e modo ativo: I/Tab desliga o
            # modo (com a lista aberta, I/Tab so fecha a lista
            # e o modo continua p/ pegar movel mirado). Desligar
            # pode mesmo de maos ocupadas/ocupada.
            _desativar_modo_inventario()
        else:
            _abrir_inventario()  # guarda maos/estado (B1)
    elif event.is_action_pressed("luz"):
        _alternar_luz(_comodo_atual())
    elif event.is_action_pressed("celular"):
        _alternar_celular_hud()
    elif event is InputEventKey and event.pressed \
            and not event.echo \
            and event.keycode == ComandoComer.TECLA \
            and not _modal_aberto():
        # J = janta: mae senta e come a porcao dela servida;
        # sem porcao, avisa o que falta (certeza pro Lukas)
        var r_janta := ComandoComer.executar(
            ComandoComer.estado_de(_rotina, self),
            _sentar)
        _avisar(r_janta["motivo"])
        _atualizar_prompt()
    elif event.is_action_pressed("ui_cancel"):
        if _posicionando != "":
            _cancelar_posicionamento(true)
    elif _logica and _logica.consumiu_tecla_trabalho(event):
        pass  # cartoes de cores/grupos (D6)
    elif event.keycode == KEY_1 and _dev_habilitado():
        # [dev] campainha manual: nao fura o respiro pos-
        # sobrecarga nem empilha visita+telefone da logica
        if _logica and _logica.ativo \
                and _logica.evento_bloqueado_manual():
            _avisar("[dev] respiro/evento ativo — campainha "
                + "manual bloqueada")
        elif _visita and _visita.tocar_campainha():
            campainha_tocou.emit()
    elif event.keycode == KEY_2 and _dev_habilitado():
        if _logica and _logica.ativo \
                and _logica.evento_bloqueado_manual():
            _avisar("[dev] respiro/evento ativo — telefone "
                + "manual bloqueado")
        else:
            telefone_tocando()
    elif event.keycode == KEY_4 and _dev_habilitado():
        # teste da marcha cansada: gira exaustao 0 -> 0,5 -> 0,85
        _exaustao_teste = (_exaustao_teste + 1) % 3
        var nivel: float = [0.0, 0.5, 0.85][_exaustao_teste]
        _jogador.set_exaustao(nivel)
        _avisar("Exaustão %.2f — %s (tecla de teste 4)" % [nivel,
            "andar cansado" if _jogador.esta_cansada()
            else "andar normal"])
    elif event.keycode == KEY_3 and _dev_habilitado():
        Audio.coracao(0.7)
        _avisar("Coracao acelerado ([dev] tecla 3; 0 desliga)")
    elif event.keycode == KEY_0 and _dev_habilitado():
        Audio.coracao(0.0)
    elif event.is_action_pressed("salvar_layout") \
            and _dev_habilitado():
        _avisar("Layout salvo!" if salvar_layout()
            else "Não consegui salvar o layout")
    elif event.is_action_pressed("carregar_layout") \
            and _dev_habilitado():
        if carregar_layout():
            _avisar("Layout carregado!")
        elif _motivo_layout != "":
            _avisar(_motivo_layout)
        else:
            _avisar("Nenhum layout salvo ainda (F6 salva)")

# ---------- cenario fixo ----------
func _ajustar_sombras() -> void:
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            var nome := mi.name.to_lower()
            if nome.contains("vidro") or nome.contains("voil") \
                    or nome.begins_with("exterior"):
                mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            if nome.contains("latao"):
                # escala exportada do Blender (x105) transforma o varao/
                # aros de latao numa parede dourada sobre a janela
                mi.visible = false
        pilha.append_array(no.get_children())

func _criar_chao_externo() -> void:
    # gramado/calcada do lado de fora da entrada (o exterior do .blend
    # fica na janela sul; aqui e so para nao cair no vazio)
    var mi := MeshInstance3D.new()
    var plano := PlaneMesh.new()
    plano.size = Vector2(40.0, 40.0)
    mi.mesh = plano
    mi.position = Vector3(5.0, -0.03, -3.0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.34, 0.47, 0.29)
    mat.roughness = 1.0
    mi.material_override = mat
    add_child(mi)
    var caminho := MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = Vector3(3.4, 0.04, 1.3)
    caminho.mesh = caixa
    caminho.position = B(-1.6, 1.05, 0.0)
    var mat2 := StandardMaterial3D.new()
    mat2.albedo_color = Color(0.56, 0.54, 0.50)
    mat2.roughness = 0.95
    caminho.material_override = mat2
    add_child(caminho)
    # cerca viva ao redor do quintal jogavel: limite visivel, sem
    # parede invisivel no meio da calcada nem fuga para tras da casa
    var corpo := StaticBody3D.new()
    corpo.name = "LimitesQuintal"
    add_child(corpo)
    var mat_cerca := StandardMaterial3D.new()
    mat_cerca.albedo_color = Color(0.20, 0.38, 0.20)
    mat_cerca.roughness = 1.0
    for cerca in [[-4.35, -1.55, 0.5, 9.7], [3.0, 3.35, 15.2, 0.5],
            [10.45, -1.55, 0.5, 9.7], [3.0, -6.55, 15.2, 0.5]]:
        var mi_cerca := MeshInstance3D.new()
        var caixa_cerca := BoxMesh.new()
        caixa_cerca.size = Vector3(cerca[2], 0.95, cerca[3])
        mi_cerca.mesh = caixa_cerca
        mi_cerca.position = Vector3(cerca[0], 0.475, cerca[1])
        mi_cerca.material_override = mat_cerca
        mi_cerca.name = "CercaViva"
        add_child(mi_cerca)
        _caixa(corpo, Vector3(cerca[0], 0.9, cerca[1]),
            Vector3(cerca[2], 1.8, cerca[3]))

func _caixa(corpo: StaticBody3D, centro: Vector3,
        tamanho: Vector3) -> CollisionShape3D:
    var forma := CollisionShape3D.new()
    var caixa := BoxShape3D.new()
    caixa.size = tamanho
    forma.shape = caixa
    forma.position = centro
    corpo.add_child(forma)
    return forma

func _criar_colisao_fixa() -> void:
    var corpo := StaticBody3D.new()
    corpo.name = "ColisaoApartamento"
    add_child(corpo)
    _caixa(corpo, Vector3(5.0, -0.06, -3.0), Vector3(30.0, 0.12, 24.0))
    _caixa(corpo, Vector3(5.0, 2.78, -3.0), Vector3(11.0, 0.16, 7.0))
    for c in CAIXAS:
        var centro := B((c[0] + c[2]) * 0.5, (c[1] + c[3]) * 0.5, c[4] * 0.5)
        var tamanho := Vector3(c[2] - c[0], c[4], c[3] - c[1])
        _caixa(corpo, centro, tamanho)
        _caixas_godot.append(AABB(centro - tamanho * 0.5, tamanho))
    for f in FIXOS:
        var b := StaticBody3D.new()
        b.collision_layer = 4  # camada 3: interativo
        b.collision_mask = 0
        b.name = "Fixo_" + f[0].replace(" ", "_")
        b.set_meta("fixo_nome", f[0])
        add_child(b)
        var centro := B((f[1] + f[3]) * 0.5, (f[2] + f[4]) * 0.5, f[5] * 0.5)
        var tamanho := Vector3(f[3] - f[1], f[5], f[4] - f[2])
        _caixa(b, centro, tamanho)
        _caixas_godot.append(AABB(centro - tamanho * 0.5, tamanho))
    # areas de giro das portas: mobilia nao pode bloquear a folha
    for area in [[-0.05, 0.30, 1.0, 1.55], [5.42, 1.05, 6.35, 2.05],
            [5.42, 3.85, 6.35, 5.55], [7.95, 2.35, 9.0, 3.28]]:
        var centro := B((area[0] + area[2]) * 0.5,
            (area[1] + area[3]) * 0.5, 1.05)
        var tamanho := Vector3(area[2] - area[0], 2.1, area[3] - area[1])
        _caixas_godot.append(AABB(centro - tamanho * 0.5, tamanho))

# ---------- portas ----------
## Direcao da folha fechada a partir da dobradica (plano XZ da Godot).
func _direcao_folha(p: Dictionary) -> Vector2:
    var cl: Vector3 = p["centro_local"]
    return Vector2(cl.x, cl.z).normalized()

func _largura_folha(p: Dictionary) -> float:
    var f: Vector3 = p["folha"]
    return maxf(f.x, f.z)

func _criar_portas() -> void:
    for p in PORTAS:
        var pivo := Node3D.new()
        pivo.add_to_group("portas")
        pivo.name = "Pivo_" + p["id"]
        var d: Vector2 = p["dobradica"]
        pivo.position = B(d.x, d.y, 0.0)
        add_child(pivo)
        var cena: PackedScene = load("res://assets/" + p["glb"])
        var folha: Node3D = cena.instantiate()
        folha.name = "Folha"
        folha.rotation.y = float(p.get("folha_yaw", 0.0))
        pivo.add_child(folha)
        var corpo := StaticBody3D.new()
        corpo.collision_layer = 4
        corpo.collision_mask = 0
        corpo.name = "CorpoPorta"
        corpo.set_meta("porta_id", p["id"])
        pivo.add_child(corpo)
        _caixa(corpo, p["centro_local"], p["folha"])
        _criar_batente(p)
        # macanetas dos dois lados nas portas internas (a de entrada
        # ja tem as duas no GLB), a 11 cm da borda da fechadura, 1,02 m
        if p["id"] != "entrada":
            var dir := _direcao_folha(p)
            var normal := Vector2(-dir.y, dir.x)
            var base := dir * (_largura_folha(p) - 0.11)
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.75, 0.62, 0.3)
            mat.metallic = 0.85
            mat.roughness = 0.35
            for lado in [-1.0, 1.0]:
                var mac := MeshInstance3D.new()
                var esfera := SphereMesh.new()
                esfera.radius = 0.035
                esfera.height = 0.07
                mac.mesh = esfera
                var pos: Vector2 = base + normal * (0.055 * lado)
                mac.position = Vector3(pos.x, 1.02, pos.y)
                mac.material_override = mat
                pivo.add_child(mac)
                var roseta := MeshInstance3D.new()
                var disco := CylinderMesh.new()
                disco.top_radius = 0.028
                disco.bottom_radius = 0.028
                disco.height = 0.012
                roseta.mesh = disco
                var rpos: Vector2 = base + normal * (0.026 * lado)
                roseta.position = Vector3(rpos.x, 1.02, rpos.y)
                var rot_roseta: Vector3 = Vector3(PI / 2.0, 0.0, 0.0) \
                    if absf(normal.y) > 0.5 else Vector3(0.0, 0.0, PI / 2.0)
                roseta.rotation = rot_roseta
                roseta.material_override = mat
                pivo.add_child(roseta)
        _portas[p["id"]] = {"pivo": pivo, "aberta": false,
            "nome": p["nome"], "aberto": p["aberto"], "tween": null,
            "dados": p}

## Batente/marco ao redor do vao (visual, sem colisao: a parede ja
## colide e o marco fica fora da passagem, sem estreitar o vao).
func _criar_batente(p: Dictionary) -> void:
    var dir := _direcao_folha(p)
    var largura := _largura_folha(p)
    var d: Vector2 = p["dobradica"]
    var origem := B(d.x, d.y, 0.0)
    if p["id"] == "entrada":
        origem.x = 0.0  # marco centrado na parede, nao na folha
    var dir3 := Vector3(dir.x, 0.0, dir.y)
    var ao_longo_z := absf(dir.y) > 0.5
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.32, 0.20, 0.12) if p["id"] == "entrada" \
        else Color(0.72, 0.58, 0.42)
    mat.roughness = 0.6
    # montantes nos dois lados do vao + travessa sobre a folha
    var pecas := [
        [-0.045, 1.08, Vector3(0.20, 2.16, 0.09) if ao_longo_z
            else Vector3(0.09, 2.16, 0.20)],
        [largura + 0.045, 1.08, Vector3(0.20, 2.16, 0.09) if ao_longo_z
            else Vector3(0.09, 2.16, 0.20)],
        [largura * 0.5, 2.145, Vector3(0.20, 0.09, largura + 0.18)
            if ao_longo_z else Vector3(largura + 0.18, 0.09, 0.20)],
    ]
    for peca in pecas:
        var mi := MeshInstance3D.new()
        var caixa := BoxMesh.new()
        caixa.size = peca[2]
        mi.mesh = caixa
        mi.position = origem + dir3 * float(peca[0]) \
            + Vector3(0.0, float(peca[1]), 0.0)
        mi.material_override = mat
        mi.name = "Batente_" + p["id"]
        add_child(mi)

## O jogador esta no caminho que a folha vai varrer? (segmento da
## folha amostrado entre o angulo atual e o alvo, na planta)
func _jogador_no_giro(p: Dictionary, de: float, para: float) -> bool:
    var d: Vector2 = p["dobradica"]
    var jogador := Vector2(_jogador.global_position.x,
        -_jogador.global_position.z)
    var largura := _largura_folha(p)
    var dir0 := _direcao_folha(p)
    for i in range(1, 9):
        var ang := lerpf(de, para, float(i) / 8.0)
        # rotacao Y da Godot no plano XZ; planta y = -z
        var dir := Vector2(dir0.x * cos(ang) + dir0.y * sin(ang),
            -( -dir0.x * sin(ang) + dir0.y * cos(ang)))
        var ponta := d + dir * largura
        var ab := ponta - d
        var t := clampf((jogador - d).dot(ab) / ab.length_squared(),
            0.0, 1.0)
        if jogador.distance_to(d + ab * t) < 0.34:
            return true
    return false

func _alternar_porta(id: String) -> bool:
    var porta: Dictionary = _portas[id]
    var pivo: Node3D = porta["pivo"]
    var alvo := 0.0 if porta["aberta"] else float(porta["aberto"])
    if _jogador_no_giro(porta["dados"], pivo.rotation.y, alvo):
        _avisar("Afaste-se um pouco — a %s precisa de espaço para %s" % [
            porta["nome"].to_lower(),
            "fechar" if porta["aberta"] else "abrir"])
        return false
    porta["aberta"] = not porta["aberta"]
    if porta["tween"]:
        (porta["tween"] as Tween).kill()
    var tween := create_tween()
    tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
    tween.tween_property(pivo, "rotation:y", alvo, 0.7) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    porta["tween"] = tween
    porta_alternada.emit(id, porta["aberta"])
    _registrar_interacao()
    _atualizar_prompt()
    return true

# ---------- luzes e interruptores ----------
func _criar_luzes_e_interruptores() -> void:
    for l in LUZES:
        var luz := OmniLight3D.new()
        luz.position = B(l[1], l[2], l[3])
        luz.light_color = l[4]
        luz.light_energy = l[5] * 0.78
        luz.omni_range = l[6]
        luz.omni_attenuation = 1.1
        luz.shadow_enabled = false
        luz.add_to_group("luzes")
        add_child(luz)
        if not _luzes.has(l[0]):
            _luzes[l[0]] = []
            _luz_acesa[l[0]] = true
        _luzes[l[0]].append(luz)
    for it in INTERRUPTORES:
        var comodo: String = it[0]
        var corpo := StaticBody3D.new()
        corpo.collision_layer = 4
        corpo.collision_mask = 0
        corpo.add_to_group("interruptores")
        corpo.name = "Interruptor_" + comodo
        corpo.set_meta("interruptor_comodo", comodo)
        corpo.position = B(it[1], it[2], it[3])
        corpo.rotation.y = it[4]
        add_child(corpo)
        _caixa(corpo, Vector3.ZERO, Vector3(0.20, 0.30, 0.08))
        var placa := MeshInstance3D.new()
        var caixa_placa := BoxMesh.new()
        caixa_placa.size = Vector3(0.09, 0.14, 0.02)
        placa.mesh = caixa_placa
        var mat_placa := StandardMaterial3D.new()
        mat_placa.albedo_color = Color(0.95, 0.94, 0.90)
        mat_placa.roughness = 0.5
        placa.material_override = mat_placa
        corpo.add_child(placa)
        var tecla := MeshInstance3D.new()
        var caixa_tecla := BoxMesh.new()
        caixa_tecla.size = Vector3(0.045, 0.07, 0.025)
        tecla.mesh = caixa_tecla
        tecla.position = Vector3(0.0, 0.0, 0.012)
        tecla.material_override = _material_tecla(true)
        corpo.add_child(tecla)
        _teclas[comodo] = tecla

func _material_tecla(acesa: bool) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    if acesa:
        m.albedo_color = Color(1.0, 0.85, 0.45)
        m.emission_enabled = true
        m.emission = Color(1.0, 0.75, 0.3)
        m.emission_energy_multiplier = 0.9
    else:
        m.albedo_color = Color(0.55, 0.55, 0.58)
    m.roughness = 0.5
    return m

## Bulbos emissivos dos pendentes acompanham o interruptor do comodo
## (antes continuavam brilhando com a luz apagada).
func _coletar_lampadas() -> void:
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D and no.name.contains("Lampada"):
            var mi := no as MeshInstance3D
            var centro := mi.global_transform * mi.get_aabb().get_center()
            var y_planta := -centro.z
            var comodo := "cozinha" if y_planta > 3.6 else "sala"
            var originais: Array = []
            for s in mi.mesh.get_surface_count():
                originais.append(mi.get_surface_override_material(s)
                    if mi.get_surface_override_material(s)
                    else mi.mesh.surface_get_material(s))
            if not _lampadas.has(comodo):
                _lampadas[comodo] = []
            _lampadas[comodo].append([mi, originais])
        pilha.append_array(no.get_children())

func _atualizar_lampadas(comodo: String, acesa: bool) -> void:
    for item in _lampadas.get(comodo, []):
        var mi: MeshInstance3D = item[0]
        for s in mi.mesh.get_surface_count():
            var original: Material = item[1][s]
            if acesa or original == null:
                mi.set_surface_override_material(s, original)
            else:
                var apagado := original.duplicate() as BaseMaterial3D
                if apagado:
                    apagado.emission_enabled = false
                    apagado.albedo_color = Color(0.45, 0.45, 0.45)
                mi.set_surface_override_material(s, apagado)

func _definir_luz(comodo: String, acesa: bool) -> void:
    if not _luzes.has(comodo):
        return
    _luz_acesa[comodo] = acesa
    for luz in _luzes[comodo]:
        (luz as OmniLight3D).visible = acesa
    (_teclas[comodo] as MeshInstance3D).material_override = \
        _material_tecla(acesa)
    _atualizar_lampadas(comodo, acesa)
    luz_alternada.emit(comodo, acesa)

func _alternar_luz(comodo: String) -> void:
    if not _luzes.has(comodo):
        _avisar("Você está fora de casa — entre para acender as luzes")
        return
    _registrar_interacao()
    _definir_luz(comodo, not _luz_acesa[comodo])
    _avisar("Luz %s %s" % [NOMES_COMODOS[comodo],
        "acesa" if _luz_acesa[comodo] else "apagada"])

func _comodo_atual() -> String:
    var x := _jogador.global_position.x
    var y := -_jogador.global_position.z
    if x < 0.0 or x > 10.0 or y < 0.0 or y > 6.0:
        return "exterior"
    if x < 4.5:
        return "cozinha" if y > 3.6 else "sala"
    if x < 5.5:
        return "corredor"
    if y < 3.2:
        return "banheiro" if x < 7.5 else "quarto_2"
    return "quarto_principal"

# ---------- mobilia: nasce no inventario, escondida ----------
func _criar_moveis_ocultos() -> void:
    var texto := FileAccess.get_file_as_string("res://assets/moveis.json")
    var dados: Dictionary = JSON.parse_string(texto)
    _total_pecas_esperado = dados["pecas"].size() \
        - PECAS_REMOVIDAS.size()
    for p in dados["pecas"]:
        var id: String = p["id"]
        if id in PECAS_REMOVIDAS:
            continue  # fora do jogo por decisao do Lukas
                      # (PECAS_REMOVIDAS, fonte unica)
        _ordem_pecas.append(id)
        var cena: PackedScene = load("res://assets/" + p["arquivo"])
        var no: Node3D = cena.instantiate()
        if id == "mesa_jantar":
            # Lukas (2026-12-27): mesa nasce vazia -- alem dos
            # utensilios pegaveis (removidos), o GLB da mesa traz
            # louca/copos/fruteira assados na malha; esconde
            # essas partes (madeira + caminho de mesa ficam)
            var pilha_mesa: Array = [no]
            while not pilha_mesa.is_empty():
                var parte: Node = pilha_mesa.pop_back()
                var nome_parte := String(parte.name)
                for marca in ["Ceramica", "Vidro", "Agua",
                        "Maca", "Laranja", "Limao", "Pera"]:
                    if nome_parte.contains(marca) \
                            and parte is Node3D:
                        (parte as Node3D).visible = false
                pilha_mesa.append_array(parte.get_children())
        no.add_to_group("pecas_mobilia")
        no.name = "Peca_" + id
        no.visible = false
        # escala opcional da peca [x, y da planta, altura]: a cama
        # de casal encolheu p/ o padrao 1,44 x 1,86 m (a queen de
        # 1,60 x 2,16 nao deixava passagem no quarto de 2,64 m)
        if p.has("escala"):
            var e: Array = p["escala"]
            no.scale = Vector3(e[0], e[2], e[1])
        add_child(no)
        var col: Array = p["colisao"]
        for prefixo in AJUSTE_COLISAO:
            if id.begins_with(prefixo):
                col = AJUSTE_COLISAO[prefixo]
        var corpo := StaticBody3D.new()
        corpo.collision_layer = 4
        corpo.collision_mask = 0
        corpo.name = "Corpo"
        corpo.set_meta("peca_id", id)
        no.add_child(corpo)
        var offset := Vector2.ZERO
        for prefixo in AJUSTE_COLISAO_OFFSET:
            if id.begins_with(prefixo):
                offset = AJUSTE_COLISAO_OFFSET[prefixo]
        var forma := _caixa(corpo, Vector3(offset.x, col[2] * 0.5, -offset.y),
            Vector3(col[0], col[2], col[1]))
        forma.disabled = true
        var centro: Array = p["centro"]
        _pecas[id] = {
            "no": no, "corpo": corpo, "forma": forma, "nome": p["nome"],
            "pesada": bool(p["pesada"]), "col": col, "offset": offset,
            "yaw": 0.0, "colocada": false,
            "centro_original": Vector2(centro[0], centro[1]),
            "altura_base": float(centro[2]),
            "apoio": bool(p.get("apoio", false)),
            "altura_peca": float(p["tamanho"][2]), "tamanho": p["tamanho"],
            "base_atual": float(centro[2]),
        }

func _aplicar_overlay(id: String, mat: Material) -> void:
    var pilha: Array = [_pecas[id]["no"]]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no.name == "CobertorDeitar":
            continue  # cobertor nao entra no destaque da peca
        if no is MeshInstance3D:
            (no as MeshInstance3D).material_overlay = mat
        pilha.append_array(no.get_children())

# ---------- papel / prancheta do inventario ----------
func _criar_papel() -> void:
    var raiz := Node3D.new()
    raiz.add_to_group("papel_inventario")
    raiz.name = "PapelInventario"
    raiz.position = B(PAPEL_POS.x, PAPEL_POS.y, 0.0)
    raiz.rotation.y = deg_to_rad(-18.0)
    add_child(raiz)
    _papel_raiz = raiz
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4
    corpo.collision_mask = 0
    corpo.name = "CorpoPapel"
    corpo.set_meta("papel", true)
    raiz.add_child(corpo)
    _papel_forma = _caixa(corpo, Vector3(0.0, 0.45, 0.0),
        Vector3(0.48, 0.9, 0.48))
    # suporte: caixote de madeira
    var caixote := MeshInstance3D.new()
    var caixa_mesh := BoxMesh.new()
    caixa_mesh.size = Vector3(0.44, 0.72, 0.44)
    caixote.mesh = caixa_mesh
    caixote.position = Vector3(0.0, 0.36, 0.0)
    var mat_madeira := StandardMaterial3D.new()
    mat_madeira.albedo_color = Color(0.55, 0.38, 0.22)
    mat_madeira.roughness = 0.85
    caixote.material_override = mat_madeira
    raiz.add_child(caixote)
    # prancheta inclinada com papel branco e linhas
    var prancheta := Node3D.new()
    prancheta.position = Vector3(0.0, 0.78, 0.0)
    prancheta.rotation.x = deg_to_rad(-32.0)
    raiz.add_child(prancheta)
    var tabua := MeshInstance3D.new()
    var tabua_mesh := BoxMesh.new()
    tabua_mesh.size = Vector3(0.34, 0.02, 0.46)
    tabua.mesh = tabua_mesh
    var mat_tabua := StandardMaterial3D.new()
    mat_tabua.albedo_color = Color(0.42, 0.28, 0.16)
    mat_tabua.roughness = 0.8
    tabua.material_override = mat_tabua
    prancheta.add_child(tabua)
    var papel := MeshInstance3D.new()
    var papel_mesh := BoxMesh.new()
    papel_mesh.size = Vector3(0.29, 0.006, 0.40)
    papel.mesh = papel_mesh
    papel.position = Vector3(0.0, 0.014, 0.01)
    var mat_papel := StandardMaterial3D.new()
    mat_papel.albedo_color = Color(0.98, 0.97, 0.92)
    mat_papel.roughness = 0.9
    mat_papel.emission_enabled = true
    mat_papel.emission = Color(0.9, 0.88, 0.8)
    mat_papel.emission_energy_multiplier = 0.25
    papel.material_override = mat_papel
    prancheta.add_child(papel)
    var mat_linha := StandardMaterial3D.new()
    mat_linha.albedo_color = Color(0.35, 0.4, 0.55)
    for i in 7:
        var linha := MeshInstance3D.new()
        var linha_mesh := BoxMesh.new()
        linha_mesh.size = Vector3(0.23 - (i % 3) * 0.04, 0.003, 0.012)
        linha.mesh = linha_mesh
        linha.position = Vector3(-0.01, 0.019, -0.14 + i * 0.045)
        linha.material_override = mat_linha
        prancheta.add_child(linha)
    # Ajuste 1: prancheta sem letreiro flutuando; mirar
    # nela mostra o prompt de abrir o inventario.

# ---------- inventario (UI) ----------
func _criar_inventario() -> void:
    # Painel retratil da HUD nova (abas/filtros/slots da
    # referencia); _inventario/_botoes_inv seguem sendo a
    # referencia que o resto do jogo e a suite consultam.
    _inventario = _hud_nova.painel_inventario()
    _inventario.visible = false
    var slots: Dictionary = _hud_nova.get("_slots")
    for id in slots:
        _botoes_inv[id] = slots[id]["botao"]
    if not _modo_menu:
        _atualizar_botoes_inventario()


func _atualizar_botoes_inventario() -> void:
    if _hud_nova:
        _hud_nova.atualizar_slots()


## ---------- K47: camera livre do inventario ----------
## So existe dentro do modo inventario: abrir a lista
## descola a camera do corpo (1a pessoa, nos olhos dela) e
## fechar a lista entra no arrumar com WASD/mouse livres,
## mae parada onde estava. Sair do modo (I) restaura
## camera, pessoa (1a/3a), mira e prompt como estavam.
## Nao e modo voo: fora do inventario nao ha camera livre,
## e dentro dela o alcance e o apartamento (clamp abaixo).
func camera_livre_ativa() -> bool:
    return _cam_livre


func _entrar_camera_livre() -> void:
    if _cam_livre:
        return
    _antes_inventario = {
        "terceira": bool(_jogador.get("terceira_pessoa")),
        "pos": _jogador.global_position,
    }
    _camera_jogador = _camera
    _livre_yaw = _jogador.rotation.y
    var pivo := _jogador.get_node_or_null("PivoCamera") \
        as Node3D
    _livre_pitch = pivo.rotation.x if pivo else 0.0
    _camera_livre_no = Camera3D.new()
    _camera_livre_no.name = "CameraLivreInventario"
    _camera_livre_no.fov = 72.0  # 1a pessoa, igual a dela
    _camera_livre_no.near = _camera_jogador.near
    _camera_livre_no.far = _camera_jogador.far
    add_child(_camera_livre_no)
    _camera_livre_no.global_position = \
        _jogador.global_position + Vector3(0.0, 1.45, 0.0)
    _camera = _camera_livre_no
    _cam_livre = true
    _aplicar_camera_livre()
    _camera_livre_no.make_current()
    _jogador.velocity = Vector3.ZERO
    _atualizar_congelamento_modal()


func _sair_camera_livre() -> void:
    if not _cam_livre:
        return
    _cam_livre = false
    _entrada_livre_touch = Vector2.ZERO
    if _camera_jogador:
        _camera = _camera_jogador
        _camera.make_current()
    if _camera_livre_no:
        _camera_livre_no.queue_free()
        _camera_livre_no = null
    # pessoa exatamente como antes de abrir (1a/3a), sem
    # transicao pendurada; mae nunca se moveu no modo
    _jogador.definir_visao(
        bool(_antes_inventario.get("terceira", false)), true)
    _antes_inventario = {}
    _atualizar_congelamento_modal()
    # mira/prompt/destaque recalculados do zero na camera
    # dela: nada do modo vaza (sem fantasma/destaque preso)
    _aplicar_destaque(_mirada, false)
    _mirada = ""
    _snap_alvo = ""
    _destaque_estado = 0
    _atualizar_mira()


func _aplicar_camera_livre() -> void:
    if _camera_livre_no:
        _camera_livre_no.rotation = Vector3(
            _livre_pitch, _livre_yaw, 0.0)


## WASD/setas no plano + Space sobe / Shift desce (roda do
## mouse tambem). Com a lista aberta navega atras do painel
## (pausado); olhar com mouse so com a lista fechada.
func _mover_camera_livre(delta: float) -> void:
    if not _camera_livre_no:
        return
    if (_pausa and _pausa.visible) or _leitura_aberta():
        return
    var entrada := Input.get_vector("mover_esquerda",
        "mover_direita", "mover_frente", "mover_tras")
    if _entrada_livre_touch.length() > 0.08:
        entrada = (entrada + _entrada_livre_touch) \
            .limit_length(1.0)
    var vertical := 0.0
    if Input.is_physical_key_pressed(KEY_SPACE):
        vertical += 1.0
    if Input.is_physical_key_pressed(KEY_SHIFT):
        vertical -= 1.0
    if entrada.length() < 0.01 and vertical == 0.0:
        return
    var frente := Basis(Vector3.UP, _livre_yaw) \
        * Vector3(0.0, 0.0, -1.0)
    var lado := Basis(Vector3.UP, _livre_yaw) \
        * Vector3(1.0, 0.0, 0.0)
    var dir := lado * entrada.x - frente * entrada.y \
        + Vector3.UP * vertical
    var pos := _camera_livre_no.global_position \
        + dir.limit_length(1.0) * 2.4 * delta
    pos.x = clampf(pos.x, -1.6, 10.4)
    pos.y = clampf(pos.y, 0.35, 2.55)
    pos.z = clampf(pos.z, -6.4, 1.6)
    # L7-8: privacidade vale pra camera tambem -- porta do
    # banheiro fechada, camera livre nao entra (nem nasce
    # la dentro: se a mae fechou a porta com a camera ja
    # dentro, ela e empurrada pra fora do retangulo)
    if _portas.has("banheiro") \
            and not bool(_portas["banheiro"]["aberta"]):
        var ret := Rect2(5.55, 0.0, 1.95, 3.2)
        if ret.has_point(Vector2(pos.x, -pos.z)):
            var antes := _camera_livre_no.global_position
            if ret.has_point(Vector2(antes.x, -antes.z)):
                pos.x = 5.35  # corredor, fora da porta
            else:
                pos = antes
    _camera_livre_no.global_position = pos


## Touch (K41): joystick move a camera, arrasto olha --
## mesmo gesto de andar/olhar, so muda quem se move.
func definir_entrada_livre_touch(vetor: Vector2) -> void:
    _entrada_livre_touch = vetor.limit_length(1.0)


func olhar_livre_touch(delta: Vector2) -> void:
    if not _cam_livre or (_inventario
            and _inventario.visible):
        return
    _livre_yaw -= delta.x * 0.0022 * 2.2
    _livre_pitch = clampf(
        _livre_pitch - delta.y * 0.0022 * 2.2,
        deg_to_rad(-75.0), deg_to_rad(75.0))
    _aplicar_camera_livre()


## Abre a caixa do inventario e ATIVA o modo inventario (Fase B1).
## Vindo do papel, a prancheta/caixote some depois desse primeiro
## uso (o papel foi pego): o inventario continua acessivel pela
## tecla I de qualquer lugar. Fechar a lista nao desliga o modo:
## e com ele ativo (lista fechada) que E pega/move movel mirado e
## F devolve; I/Tab com a lista fechada desliga o modo.
func _abrir_inventario(do_papel := false) -> bool:
    # Correcao B1: maos ocupadas (controle, utensilio, item
    # da rotina, movel) ou estado ocupado (sentada, deitada,
    # vaso, preparando, telefone, roupa, bocejo) nao abre --
    # aviso claro, papel continua no lugar p/ tentar depois
    var motivo := _motivo_nao_abrir_inventario()
    if motivo != "":
        _avisar(motivo)
        return false
    _cancelar_bocejo()  # ativar o modo cancela bocejo (B2)
    _modo_inventario = true
    _entrar_camera_livre()  # K47: 1a pessoa livre, pausa igual
    _registrar_interacao()
    if do_papel and not _papel_usado:
        _papel_usado = true
        if _papel_raiz:
            _papel_raiz.visible = false
        if _papel_forma:
            _papel_forma.disabled = true
        _caixas_godot.erase(_papel_aabb)
        if _mirada == "papel":
            _mirada = ""
    if not _modo_menu:
        _atualizar_botoes_inventario()
    _hud_nova.mostrar_inventario()
    _jogador.inventario_aberto = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _prompt.visible = false
    # estilo Sims: abrir o inventario PAUSA o jogo
    _atualizar_congelamento_modal()
    return true

func _fechar_inventario() -> void:
    _hud_nova.esconder_inventario()
    _jogador.inventario_aberto = false
    # fechar retoma o jogo (leitura por baixo continua modal)
    _atualizar_congelamento_modal()
    if not _leitura_aberta() \
            and not (_hud_nova and _hud_nova.modo_touch()):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _hud_nova.definir_modo_inventario_ativo(_modo_inventario)
    # modo continua ativo na camera livre p/ arrumar o movel
    # mirado; abrir/navegar/fechar nao moveu nada ate aqui
    _atualizar_mira()
    _avisar("📋 Câmera livre — WASD voa · mouse olha · "
        + "Space/Shift sobe/desce · E pega o móvel mirado · "
        + "F devolve · I sai do modo")

## I/Tab com a lista fechada: sai do modo de arrumar a casa;
## E volta a so usar a casa (sentar, abrir, ligar). K47: sair
## cancela o fantasma SEM confirmar (peca pegada volta ao
## lugar original, peca da lista volta pra lista) e restaura
## camera/pessoa/mira/prompt -- sem residual nenhum.
func _desativar_modo_inventario() -> void:
    if _posicionando != "":
        _cancelar_posicionamento(false)
    _modo_inventario = false
    if _inventario and _inventario.visible:
        _hud_nova.esconder_inventario()
        _jogador.inventario_aberto = false
        _atualizar_congelamento_modal()
    if _hud_nova:
        _hud_nova.definir_modo_inventario_ativo(false)
    _sair_camera_livre()
    if not _leitura_aberta() \
            and not (_hud_nova and _hud_nova.modo_touch()):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _avisar("Modo inventário desligado — E usa a casa · "
        + "I arruma os móveis")

func _escolher_do_inventario(id: String) -> void:
    # inventario aberto e modal (pausa), mas escolher a peca
    # e justamente sair dele p/ posicionar: so pausa/leitura
    # por cima bloqueiam
    if (_pausa and _pausa.visible) or _leitura_aberta():
        return
    if _pecas[id]["colocada"]:
        return
    # Correcao B1: escolher da lista tambem guarda maos
    # ocupadas/estado ocupado (a lista pode ter ficado aberta
    # enquanto o estado mudou, ex. telefone tocou)
    var motivo := _motivo_nao_abrir_inventario()
    if motivo != "":
        _avisar(motivo)
        return
    _modo_inventario = true
    _entrar_camera_livre()  # K47: posiciona olhando o comodo
    _hud_nova.esconder_inventario()
    _jogador.inventario_aberto = false
    _atualizar_congelamento_modal()  # despausa p/ posicionar
    if not (_hud_nova and _hud_nova.modo_touch()):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _hud_nova.definir_modo_inventario_ativo(_modo_inventario)
    Audio.efeito("selecionar_moveis")
    _iniciar_posicionamento(id)

# ---------- posicionar peca do inventario (fantasma) ----------
func _iniciar_posicionamento(id: String) -> bool:
    var motivo := _motivo_nao_abrir_inventario()
    if motivo != "":
        _avisar(motivo)
        return false
    _posicionando = id
    _origem_posicionando = {}
    _yaw = 0.0
    var no: Node3D = _pecas[id]["no"]
    no.visible = true
    no.rotation.y = 0.0
    _pecas[id]["forma"].disabled = true
    _seguir_fantasma()
    _atualizar_prompt()
    return true

func _seguir_fantasma() -> void:
    var p: Dictionary = _pecas[_posicionando]
    var no: Node3D = p["no"]
    var origem := _camera.global_position
    var direcao := -_camera.global_transform.basis.z
    var alvo := origem + direcao * 2.6
    if absf(direcao.y) > 0.02:
        var t := -origem.y / direcao.y
        if t > 0.4 and t < 7.0:
            alvo = origem + direcao * t
    if p["apoio"]:
        # mira direto no tampo (bancada/ilha/mesa) quando houver
        var consulta := PhysicsRayQueryParameters3D.create(
            origem, origem + direcao * 7.0)
        consulta.collision_mask = 5
        consulta.exclude = [_jogador.get_rid(), p["corpo"].get_rid()]
        var hit := get_world_3d().direct_space_state.intersect_ray(consulta)
        if not hit.is_empty() and hit["normal"].y > 0.7 \
                and hit["position"].y > 0.3 and hit["position"].y < 1.2:
            alvo = hit["position"]
    alvo.y = p["altura_base"]
    alvo.x = clampf(alvo.x, 0.25, 9.75)
    alvo.z = clampf(alvo.z, -5.75, -0.25)
    # nao posiciona longe demais de quem olha (mae fora do
    # modo, camera livre dentro dele -- K47)
    var centro_olhar := _camera.global_position \
        if _cam_livre else _jogador.global_position
    var delta := alvo - centro_olhar
    delta.y = 0.0
    if delta.length() > 5.0:
        alvo = centro_olhar + delta.normalized() * 5.0
    # geladeira perto do final do L encaixa certinha na ponta da bancada
    if _posicionando == "geladeira" \
            and Vector2(alvo.x, -alvo.z).distance_to(GELADEIRA_FIM_L) < 0.65 \
            and absf(wrapf(_yaw + PI / 2.0, -PI, PI)) < 0.4:
        alvo.x = GELADEIRA_FIM_L.x
        alvo.z = -GELADEIRA_FIM_L.y
        _yaw = -PI / 2.0
    # peca de apoio assenta no tampo se couber inteira; senao no chao
    alvo.y = _altura_apoio(_posicionando, alvo, _yaw) if p["apoio"] else p["altura_base"]
    no.global_position = alvo
    no.rotation.y = _yaw
    # sem linha de visao (parede/movel entre camera e alvo) nao coloca:
    # antes dava para posicionar atraves da parede no comodo vizinho
    _fantasma_sem_visao = false
    var destino := alvo + Vector3(0.0, 0.25, 0.0)
    var consulta_visao := PhysicsRayQueryParameters3D.create(
        origem, destino)
    consulta_visao.collision_mask = 5
    consulta_visao.exclude = [_jogador.get_rid(),
        p["corpo"].get_rid()]
    var excluidos_visao: Array = consulta_visao.exclude
    if _rotina:
        excluidos_visao.append_array(_rotina.rids_corpos())
    if _cozinha:
        excluidos_visao.append_array(
            _cozinha.rids_articulados(_posicionando))
    consulta_visao.exclude = excluidos_visao
    var hit_visao := get_world_3d().direct_space_state \
        .intersect_ray(consulta_visao)
    if not hit_visao.is_empty() and origem.distance_to(
            hit_visao["position"]) < origem.distance_to(destino) - 0.35:
        _fantasma_sem_visao = true
    _fantasma_valido = not _fantasma_sem_visao \
        and _posicao_valida(_posicionando, alvo, _yaw)
    _aplicar_overlay(_posicionando,
        _mat_fantasma_ok if _fantasma_valido else _mat_fantasma_ruim)
    _atualizar_prompt()

func _confirmar_posicionamento() -> void:
    if _posicionando == "":
        return
    if not _fantasma_valido:
        _avisar("Aqui não cabe — procure um lugar verde")
        return
    var id := _posicionando
    var p: Dictionary = _pecas[id]
    p["colocada"] = true
    p["yaw"] = _yaw
    p["base_atual"] = (p["no"] as Node3D).global_position.y
    p["forma"].disabled = false
    _aplicar_overlay(id, null)
    _posicionando = ""
    _origem_posicionando = {}
    Audio.efeito("confirme", -4.0)
    peca_colocada.emit(id)
    _registrar_interacao()
    _avisar("%s colocada! Câmera livre: E pega outro móvel · "
        % p["nome"] + "F devolve · I sai do modo")
    _atualizar_prompt()

## K47: pegar movel colocado na camera livre vira o MESMO
## fantasma verde/vermelho do posicionar (K46), guardando o
## lugar original. Confirmar (E/clique) e o unico gesto que
## move; Esc/I sem confirmar restauram posicao/yaw/base.
func _pegar_livre(id: String) -> bool:
    var motivo := _motivo_nao_mover_peca(id, false)
    if motivo != "":
        _avisar("%s não sai agora: %s"
            % [_pecas[id]["nome"], motivo])
        return false
    _registrar_interacao()
    Audio.efeito("selecionar_moveis")
    var no: Node3D = _pecas[id]["no"]
    _origem_posicionando = {"id": id,
        "pos": no.global_position,
        "yaw": float(_pecas[id]["yaw"]),
        "base": float(_pecas[id]["base_atual"])}
    _posicionando = id
    _yaw = float(_pecas[id]["yaw"])
    _pecas[id]["colocada"] = false
    _pecas[id]["forma"].disabled = true
    _seguir_fantasma()
    _atualizar_prompt()
    return true


## F com fantasma na mira: peca pegada devolve pro
## inventario de verdade; peca vinda da lista volta pra
## lista (reabre). Gesto explicito, nunca automatico.
func _devolver_posicionando() -> void:
    var id := _posicionando
    if _origem_posicionando.get("id", "") == id:
        _restaurar_origem_posicionando()
        _devolver(id)
    else:
        _cancelar_posicionamento(true)


func _restaurar_origem_posicionando() -> void:
    var id: String = _origem_posicionando["id"]
    var p: Dictionary = _pecas[id]
    var no: Node3D = p["no"]
    no.global_position = _origem_posicionando["pos"]
    no.rotation.y = float(_origem_posicionando["yaw"])
    no.visible = true
    p["yaw"] = float(_origem_posicionando["yaw"])
    p["base_atual"] = float(_origem_posicionando["base"])
    p["colocada"] = true
    p["forma"].disabled = false
    _aplicar_overlay(id, null)
    _posicionando = ""
    _origem_posicionando = {}


func _cancelar_posicionamento(reabrir: bool) -> void:
    if _posicionando == "":
        return
    if _origem_posicionando.get("id", "") == _posicionando:
        var nome: String = _pecas[_posicionando]["nome"]
        _restaurar_origem_posicionando()
        if reabrir:
            _avisar("%s voltou pro lugar — nada se moveu · "
                % nome + "I sai do modo")
            _atualizar_mira()
        return
    var no: Node3D = _pecas[_posicionando]["no"]
    no.visible = false
    _aplicar_overlay(_posicionando, null)
    _posicionando = ""
    if reabrir:
        _abrir_inventario()

## Correcoes B2/B3/C3: por que esta peca nao pode ser
## pega/movida (devolver=false) ou devolvida ao inventario
## (devolver=true) agora, ou "" se pode. Cobre mae ocupada/
## bocejando, maos ocupadas, gente sentada/deitada/dormindo
## ou a caminho do assento/cama, objeto da sala em cima da
## peca (controle nao some com a mesa) e peca em uso pela
## rotina de cozinhar (cozinha_rotina.motivo_peca_em_uso).
func _motivo_nao_mover_peca(id: String,
        devolver: bool, so_peca := false) -> String:
    if devolver and _carregando == id:
        return ""  # devolver o que carrega sempre libera as maos
    if not so_peca:
        var ocupada := _motivo_mae_ocupada()
        if ocupada != "":
            return ocupada
        # maos: devolver a peca que ela esta carregando pode;
        # qualquer outra coisa na mao bloqueia pegar/devolver
        if _carregando != id:
            var na_mao := _item_na_mao()
            if na_mao != "":
                return "mãos ocupadas com %s — pouse ou devolva " \
                    % na_mao + "(F) primeiro"
    if _sentado_em == id or _filho.sentado_em == id:
        return "tem gente sentada aí — levanta primeiro"
    if _filho.has_method("assento_alvo") \
            and _filho.assento_alvo() == id:
        return "o filho está a caminho desse assento"
    if _visita and _visita.has_method("assento_reservado") \
            and _visita.assento_reservado() == id:
        return "a visita está usando esse assento"
    if id == "cama_casal":
        if _deitada_em != "":
            return "ela está deitada aí — levanta primeiro (E)"
        if _filho.esta_dormindo() \
                or _filho.fase_dormir() != "":
            return "o filho está dormindo/a caminho da cama"
    if _casa:
        var em_cima: String = _casa.objeto_sobre_peca(id)
        if em_cima != "":
            return "tem %s em cima — tire antes de %s" % [
                em_cima, "devolver" if devolver else "mover"]
    if _rotina:
        var em_uso: String = _rotina.motivo_peca_em_uso(
            id, devolver)
        if em_uso != "":
            return em_uso
    return ""

func _devolver(id: String) -> bool:
    var p: Dictionary = _pecas[id]
    if not p["colocada"] and _carregando != id:
        return false
    var motivo := _motivo_nao_mover_peca(id, true)
    if motivo != "":
        _avisar("%s não volta agora: %s" % [p["nome"], motivo])
        return false
    p["colocada"] = false
    p["forma"].disabled = true
    (p["no"] as Node3D).visible = false
    _aplicar_overlay(id, null)
    if _carregando == id:
        _carregando = ""
        _jogador.fator_velocidade = 1.0
    Audio.efeito("selecionar_moveis", -3.0)
    peca_devolvida.emit(id)
    _registrar_interacao()
    if id == "geladeira":
        # decisao registrada (C3): comida dentro acompanha a
        # geladeira pro inventario e volta com ela
        _avisar("Geladeira voltou ao inventário — "
            + "a comida foi junto")
    else:
        _avisar("%s voltou ao inventário" % p["nome"])
    _atualizar_prompt()
    return true

# ---------- mirar / pegar / girar / soltar ----------
## K46: corpo sem meta conhecido? (parede/caixa fixa do
## apartamento, pote, mercado, pracinha...)
func _sem_meta_mira(corpo: Object) -> bool:
    return not corpo.has_meta("peca_id") \
        and not corpo.has_meta("utensilio_id") \
        and not corpo.has_meta("casa_id") \
        and not corpo.has_meta("objeto_id") \
        and not corpo.has_meta("porta_id") \
        and not corpo.has_meta("interruptor_comodo") \
        and not corpo.has_meta("papel") \
        and not corpo.has_meta("pedido_id") \
        and not corpo.has_meta("rotina_id") \
        and not corpo.has_meta("cozinha_id") \
        and not corpo.has_meta("fixo_nome")


## Alcance vigente da selecao: mao (ALCANCE) no jogo normal,
## arrumacao (ALCANCE_ARRUMAR) no modo inventario/camera
## livre. Ver constantes ALCANCE_* no topo.
func _alcance_mira() -> float:
    return ALCANCE_ARRUMAR if (_modo_inventario \
        or _cam_livre) else ALCANCE


## Limite de um candidato da mira: peca pesada pede estar
## mais perto; TV so alcanca longe com o controle na mao
## (remoto); o resto segue o alcance vigente.
func _alcance_candidato(candidato: String) -> float:
    if candidato == "casa:sala_tv" and _casa \
            and _casa.carregando() == "controle_sala":
        return ALCANCE_CONTROLE_TV
    if candidato.begins_with("peca:"):
        var id := candidato.trim_prefix("peca:")
        if _pecas.has(id) and _pecas[id]["pesada"]:
            return ALCANCE_PESADA_ARRUMAR \
                if (_modo_inventario or _cam_livre) \
                else ALCANCE_PESADA
    return _alcance_mira()


func _atualizar_mira() -> void:
    var achou := ""
    var achou_dist := INF
    var de := _camera.global_position
    var direcao := -_camera.global_transform.basis.z
    # K47: na camera livre o alcance e da camera (ela esta
    # parada longe); fora do modo, do peito dela como sempre
    var referencia := _camera.global_position if _cam_livre \
        else _jogador.global_position + Vector3(0.0, 1.2, 0.0)
    # o raio vai ate o maior limite possivel agora (TV com
    # controle); cada candidato confere o limite dele abaixo
    var alcance_raio := _alcance_mira()
    if _casa and _casa.carregando() == "controle_sala":
        alcance_raio = maxf(alcance_raio, ALCANCE_CONTROLE_TV)
    var para := de + direcao \
        * (alcance_raio + de.distance_to(referencia))
    # Fase C: coleta os hits do raio em ordem -- comida dentro
    # da geladeira/armario/forno/micro fica atras da casca e da
    # folha; com a porta aberta, a mira chega no item (a rotina
    # decide o que e bloqueio de verdade). Sem isso, pegar
    # comida da geladeira seria impossivel de mirar.
    var hits: Array = []
    var excluidos: Array = [_jogador.get_rid()]
    for i in 7:
        var consulta := PhysicsRayQueryParameters3D.create(de, para)
        consulta.collision_mask = 5
        consulta.exclude = excluidos
        var hit := get_world_3d().direct_space_state \
            .intersect_ray(consulta)
        if hit.is_empty() or referencia.distance_to(
                hit["position"]) > alcance_raio:
            break
        hits.append(hit)
        excluidos.append(hit["rid"])
    var bloqueios: Array = []
    var fallback := ""
    var fallback_dist := INF
    # K46: caixa fixa baixa do apartamento (bancada/vaso) na
    # frente so deixa passar folha da cozinha, interativo da
    # casa e item da rotina dentro do modulo -- peca/objeto/
    # porta atras dela nao e mais pegavel atraves da bancada.
    var bloqueio_baixo := false
    for hit in hits:
        var corpo: Object = hit["collider"]
        var dist_hit: float = referencia.distance_to(
            hit["position"])
        # K46: parede/vidro/teto do apartamento (corpo sem
        # meta, hit alto) bloqueia de verdade -- antes era
        # "atravessavel" e dava pra mirar/pegar item, porta
        # e interruptor atraves da parede. Mercado/pracinha
        # ficam como estavam (placa do taxi e intencional).
        if _sem_meta_mira(corpo) \
                and corpo.name == "ColisaoApartamento" \
                and hit["position"].y > 1.05:
            break
        if corpo.has_meta("rotina_id") and _rotina:
            var id_rotina: String = corpo.get_meta("rotina_id")
            if dist_hit <= _alcance_mira() \
                    and _rotina.mira_acessivel(id_rotina,
                        bloqueios):
                achou = "rotina:" + id_rotina
                achou_dist = dist_hit
                break
            bloqueios.append(corpo)
            continue
        if corpo.has_meta("cozinha_id") and _cozinha \
                and dist_hit <= _alcance_mira() \
                and _cozinha.esta_aberto(
                    corpo.get_meta("cozinha_id")) \
                and not _cozinha.folha_animando(
                    corpo.get_meta("cozinha_id")) \
                and (fallback == "" or (fallback in
                    ["peca:geladeira", "peca:microondas"]
                    and corpo.get_meta("cozinha_id")
                        .begins_with(fallback
                            .trim_prefix("peca:") + ":"))):
            # Ajuste 2: folha ABERTA na frente do raio e a
            # mira dela (E fecha) -- nao atravessa p/ pegar
            # o item atras dela. Era o defeito da porta do
            # armario baixo: mirando a folha aberta com a
            # panela atras, o prompt virava "pegar panela"
            # e nunca fechava. Pegar pelo vao aberto (sem a
            # folha no raio) continua valendo, e com item
            # na mao a regra C5 decide folha x fantasma.
            # Folha ainda animando nao vence: ela varre o
            # raio e a mira flipava folha/item no tween.
            achou = "cozinha:" + corpo.get_meta("cozinha_id")
            achou_dist = dist_hit
            break
        if fallback == "":
            var candidato := ""
            if corpo.has_meta("peca_id"):
                var id: String = corpo.get_meta("peca_id")
                if _pecas[id]["colocada"]:
                    candidato = "peca:" + id
            elif corpo.has_meta("cozinha_id"):
                candidato = "cozinha:" \
                    + corpo.get_meta("cozinha_id")
            elif corpo.has_meta("utensilio_id"):
                candidato = "utensilio:" \
                    + corpo.get_meta("utensilio_id")
            elif corpo.has_meta("casa_id"):
                candidato = "casa:" + corpo.get_meta("casa_id")
            elif corpo.has_meta("objeto_id"):
                candidato = "objeto:" \
                    + corpo.get_meta("objeto_id")
            elif corpo.has_meta("porta_id"):
                candidato = "porta:" + corpo.get_meta("porta_id")
            elif corpo.has_meta("interruptor_comodo"):
                candidato = "interruptor:" \
                    + corpo.get_meta("interruptor_comodo")
            elif corpo.has_meta("papel"):
                candidato = "papel"
            elif corpo.has_meta("pedido_id"):
                candidato = "pedido:" + corpo.get_meta("pedido_id")
            elif corpo.has_meta("fixo_nome"):
                candidato = "fixo:" + corpo.get_meta("fixo_nome")
            # distancia de selecao: candidato alem do limite
            # dele nao vira alvo (o hit continua bloqueando o
            # que esta atras, pela regra do atravessavel)
            if candidato != "" and dist_hit \
                    > _alcance_candidato(candidato):
                candidato = ""
            # K46: atras de caixa fixa baixa, so cozinha/casa
            # (folha/vaso dentro do modulo) viram fallback
            if candidato != "" and not (bloqueio_baixo \
                    and not candidato.begins_with("cozinha:") \
                    and not candidato.begins_with("casa:")):
                fallback = candidato
                fallback_dist = dist_hit
        elif fallback in ["peca:geladeira", "peca:microondas"] \
                and corpo.has_meta("cozinha_id") \
                and corpo.get_meta("cozinha_id").begins_with(
                    fallback.trim_prefix("peca:") + ":"):
            # a folha da geladeira/micro fica na frente do corpo:
            # mirar a porta abre, nao move a peca (Fase C)
            fallback = "cozinha:" + corpo.get_meta("cozinha_id")
            fallback_dist = dist_hit
        # casca/folha/caixa fixa podem esconder item da rotina
        # atras (geladeira, armario, forno, micro): continua o
        # raio; qualquer outro hit decide na hora
        var atravessavel: bool = corpo.has_meta("cozinha_id") \
            or corpo.has_meta("fixo_nome") \
            or (corpo.has_meta("peca_id") \
                and corpo.get_meta("peca_id") \
                in ["geladeira", "microondas"]) \
            or _sem_meta_mira(corpo)
        if atravessavel:
            if _sem_meta_mira(corpo) \
                    and corpo.name == "ColisaoApartamento":
                bloqueio_baixo = true
            bloqueios.append(corpo)
            continue
        achou = fallback
        achou_dist = fallback_dist
        break
    if achou == "":
        achou = fallback
        achou_dist = fallback_dist
    # K46 snap de mira: raio exato mandou em alvo de verdade
    # (folha, porta, item, interativo) fica; se achou nada ou
    # so a superficie atras (fixo/peca), o pegavel perto do
    # eixo vira o alvo. Mesmo _mirada p/ E, prompt e touch.
    _mirada_via_snap = false
    # K47: arrumando, peca mirada e o alvo -- o snap nao
    # rouba pra item em cima dela (controle na mesa): quem
    # responde e o motivo honesto "tem X em cima"
    if achou == "" or achou.begins_with("fixo:") \
            or (achou.begins_with("peca:")
                and not _modo_inventario):
        var snap := _snap_mira(de, direcao, referencia,
            achou, achou_dist)
        if snap != "":
            achou = snap
            _mirada_via_snap = true
    if achou.begins_with("rotina:") \
            or achou.begins_with("objeto:") \
            or achou.begins_with("utensilio:"):
        _snap_alvo = achou
    var estado := _estado_destaque(achou)
    if achou != _mirada or estado != _destaque_estado:
        _aplicar_destaque(_mirada, false)
        _mirada = achou
        _destaque_estado = estado
        _aplicar_destaque(_mirada, true)
    _atualizar_prompt()


## K46: 0 ciano (so olhando), 1 verde do fantasma (E
## faz/pega), 2 vermelho (nao pega agora: maos ocupadas,
## movel bloqueado, papel sem inventario).
func _estado_destaque(mirada: String) -> int:
    if mirada == "" or mirada.begins_with("fixo:"):
        return 0
    if mirada.begins_with("rotina:") \
            or mirada.begins_with("objeto:") \
            or mirada.begins_with("utensilio:"):
        if _item_na_mao() == "":
            return 1
        # com item na mao, mirar pode ser colocar/servir:
        # ciano, e o fantasma/prompt dizem verde/vermelho
        if (_rotina and _rotina.carregando() != "") \
                or (_casa and _casa.carregando() != "") \
                or (_cozinha and _cozinha.carregando() != ""):
            return 0
        return 2
    if mirada.begins_with("peca:"):
        var id := mirada.trim_prefix("peca:")
        if _modo_inventario:
            return 2 if _motivo_nao_mover_peca(id, false) != "" \
                else 1
        return 1 if _cama_perto(id) or _assento_perto(id) else 0
    if mirada == "casa:sala_tv" and _casa \
            and _casa.carregando() != "controle_sala":
        return 0
    if mirada == "papel" \
            and _motivo_nao_abrir_inventario() != "":
        return 2
    return 1


func _mat_estado(estado: int) -> Material:
    if estado == 1:
        return _mat_fantasma_ok
    if estado == 2:
        return _mat_fantasma_ruim
    return _mat_destaque


func _overlay_no(raiz: Node, mat: Material) -> void:
    if raiz == null:
        return
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            (no as MeshInstance3D).material_overlay = mat
        pilha.append_array(no.get_children())


## K46: destaque unificado -- inclusive utensilio, porta,
## interruptor e papel, que antes so tinham prompt.
func _aplicar_destaque(mirada: String, ligado: bool) -> void:
    if mirada == "":
        return
    var mat: Material = _mat_estado(_destaque_estado) \
        if ligado else null
    if mirada.begins_with("peca:"):
        _aplicar_overlay(mirada.trim_prefix("peca:"), mat)
    elif mirada.begins_with("cozinha:") and _cozinha:
        _cozinha.destacar(mirada.trim_prefix("cozinha:"),
            ligado, _destaque_estado)
    elif mirada.begins_with("utensilio:") and _cozinha:
        _cozinha.destacar_utensilio(
            mirada.trim_prefix("utensilio:"),
            ligado, _destaque_estado)
    elif mirada.begins_with("rotina:") and _rotina:
        _rotina.destacar(mirada.trim_prefix("rotina:"),
            ligado, _destaque_estado)
    elif mirada.begins_with("casa:") and _casa:
        _casa.destacar(mirada.trim_prefix("casa:"),
            ligado, _destaque_estado)
    elif mirada.begins_with("objeto:") and _casa:
        _casa.destacar_objeto(
            mirada.trim_prefix("objeto:"),
            ligado, _destaque_estado)
    elif mirada.begins_with("porta:"):
        var id_porta := mirada.trim_prefix("porta:")
        if _portas.has(id_porta):
            _overlay_no(_portas[id_porta]["pivo"], mat)
    elif mirada.begins_with("interruptor:"):
        var comodo := mirada.trim_prefix("interruptor:")
        if _teclas.has(comodo):
            (_teclas[comodo] as MeshInstance3D) \
                .material_overlay = mat
    elif mirada == "papel":
        _overlay_no(_papel_raiz, mat)


## K46 snap: pegavel mais perto do eixo da mira dentro da
## tolerancia, no mesmo alcance do raio exato e sem
## atravessar parede/porta fechada/movel (oclusao abaixo).
## Nao rouba alvo de superficie muito mais perto que ele.
func _snap_mira(de: Vector3, direcao: Vector3,
        referencia: Vector3, achou_exato: String,
        dist_exato: float) -> String:
    if _posicionando != "" or _carregando != "":
        return ""  # movel na mao: o fantasma manda
    var candidatos: Array = []
    if _rotina:
        candidatos.append_array(_rotina.alvos_snap())
    if _casa:
        candidatos.append_array(_casa.alvos_snap())
    if _cozinha:
        candidatos.append_array(_cozinha.alvos_snap())
    var melhor := ""
    var melhor_score := INF
    for c in candidatos:
        var no: Node3D = c["no"]
        var centro: Vector3 = no.global_position + Vector3(
            0.0, clampf(float(c["altura"]) * 0.5, 0.03, 0.35),
            0.0)
        var t := (centro - de).dot(direcao)
        if t < 0.25:
            continue
        var dist_ref := referencia.distance_to(centro)
        if dist_ref > _alcance_mira():
            continue
        var perp := (de + direcao * t).distance_to(centro)
        var tolerancia := clampf(float(c["raio"]) + 0.07,
            SNAP_TOL_MIN, SNAP_TOL_MAX)
        if c["mirada"] == _snap_alvo:
            tolerancia *= SNAP_HISTERESE
        if perp > tolerancia:
            continue
        if achou_exato != "" \
                and dist_ref > dist_exato + 0.45:
            continue
        if _snap_ocluido(de, centro, c):
            continue
        var score := perp / tolerancia + dist_ref * 0.02
        if score < melhor_score:
            melhor_score = score
            melhor = c["mirada"]
    if melhor != "":
        _snap_alvo = melhor
    return melhor


## K46: linha de visao camera -> centro do item. Parede do
## apartamento, porta/folha fechada, movel e outro item na
## frente bloqueiam; a superficie que apoia o item (tampo
## raspando o raio) e a casca/folha aberta do compartimento
## dele nao -- essa parte quem decide e mira_acessivel.
func _snap_ocluido(de: Vector3, centro: Vector3,
        candidato: Dictionary) -> bool:
    var mirada: String = candidato["mirada"]
    var base_y: float = (candidato["no"] as Node3D) \
        .global_position.y
    var bloqueios: Array = []
    var excluidos: Array = [_jogador.get_rid()]
    for i in 6:
        var consulta := PhysicsRayQueryParameters3D.create(
            de, centro)
        consulta.collision_mask = 5
        consulta.exclude = excluidos
        var hit := get_world_3d().direct_space_state \
            .intersect_ray(consulta)
        if hit.is_empty():
            break
        var pos: Vector3 = hit["position"]
        if de.distance_to(pos) >= de.distance_to(centro) - 0.02:
            break
        var corpo: Object = hit["collider"]
        excluidos.append(hit["rid"])
        # o proprio item: chegou
        if mirada.begins_with("rotina:") \
                and corpo.has_meta("rotina_id") \
                and corpo.get_meta("rotina_id") \
                == mirada.trim_prefix("rotina:"):
            break
        if mirada.begins_with("objeto:") \
                and corpo.has_meta("objeto_id") \
                and corpo.get_meta("objeto_id") \
                == mirada.trim_prefix("objeto:"):
            break
        if mirada.begins_with("utensilio:") \
                and corpo.has_meta("utensilio_id") \
                and corpo.get_meta("utensilio_id") \
                == mirada.trim_prefix("utensilio:"):
            break
        if _sem_meta_mira(corpo):
            if corpo.name == "ColisaoApartamento" \
                    and pos.y > 1.05:
                return true  # parede/vidro/teto
            if pos.y <= base_y + 0.03:
                continue  # tampo que apoia o item
            # caixa fixa na frente: item da rotina dentro do
            # modulo (pia/bancada/armario baixo) continua,
            # o resto esta atras da bancada de verdade
            if mirada.begins_with("rotina:") and _rotina \
                    and _rotina.local_item(
                        mirada.trim_prefix("rotina:")) in [
                        "pia", "bancada", "fogao",
                        "armario_baixo", "forno",
                        "geladeira", "freezer",
                        "microondas"]:
                bloqueios.append(corpo)
                continue
            return true
        if corpo.has_meta("cozinha_id"):
            if mirada.begins_with("rotina:"):
                bloqueios.append(corpo)
                continue
            return true  # folha na frente do objeto
        if corpo.has_meta("peca_id"):
            var id_peca: String = corpo.get_meta("peca_id")
            if id_peca in ["mesa_jantar", "mesa_centro",
                    "rack_tv", "escrivaninha",
                    "mesa_cabeceira"] \
                    and pos.y <= centro.y + 0.02:
                continue  # tampo de apoio raspando
            if mirada.begins_with("rotina:"):
                bloqueios.append(corpo)
                continue
            return true
        if corpo.has_meta("fixo_nome"):
            if pos.y <= base_y + 0.04:
                continue
            if mirada.begins_with("rotina:"):
                bloqueios.append(corpo)
                continue
            return true
        return true  # outro item/porta/interativo na frente
    if mirada.begins_with("rotina:") and _rotina:
        # sempre: folha do lado fechada bloqueia mesmo sem
        # bloqueio no raio (diagonal pelo vao vizinho aberto
        # nao pega o item do outro lado -- Ajuste 2)
        return not _rotina.mira_acessivel(
            mirada.trim_prefix("rotina:"), bloqueios)
    return false


## Escreve no prompt principal sem estourar a tela:
## texto curto fica na fileira de sempre (fonte 23,
## -196..-156); texto longo reduz p/ fonte 20 e ganha a
## 2a linha (caixa -196..-132, barra comeca a -122), com
## quebra automatica na caixa de 1180 px. O topo nunca
## muda (-196), entao a fileira do Ajuste 1 nao se move.
func _definir_prompt(texto: String) -> void:
    if not _prompt:
        return
    var longo := texto.length() > 92
    _prompt.add_theme_font_size_override("font_size",
        20 if longo else 23)
    _prompt.size.y = 64 if longo else 40
    _prompt.text = texto


## Cafe pronto esperando dentro do micro-ondas? O prompt
## de mirar o micro diz isso em vez do generico de mover.
func _cafe_pronto_no_micro() -> bool:
    if not _rotina:
        return false
    for copo_id in ["xicara_mae", "xicara_filho",
            "copo_mae", "copo_filho"]:
        if _rotina.tem_item(copo_id) \
                and _rotina.cafe_do_copo(copo_id) == "pronto" \
                and _rotina.local_item(copo_id) \
                == "microondas":
            return true
    return false


func _atualizar_prompt() -> void:
    if not _prompt or Time.get_ticks_msec() / 1000.0 < _aviso_ate:
        return
    if _painel_hud_aberto():
        _prompt.visible = false  # nada atras de painel
        if _mira_label:
            _mira_label.visible = false
        return
    if _diretor and _diretor.rodando():
        _prompt.visible = false  # cutscene I7 sem HUD por cima
        if _mira_label:
            _mira_label.visible = false
        return
    if _pedidos and (_pedidos.ui_aberta() or _pedidos.ocupado()):
        _definir_prompt(_pedidos.prompt(_mirada.trim_prefix(
            "pedido:")) if _mirada.begins_with("pedido:") else "")
        _prompt.visible = _prompt.text != ""
        return
    var texto := ""
    if _deitada_em != "":
        texto = "E — levantar da cama"
    elif _sentado_em != "" and _casa \
            and _casa.carregando() == "controle_sala" \
            and _mirada == "casa:sala_tv":
        # Correcao B6: TV sentada com o controle, sem levantar
        texto = "E/clique — %s a TV sentada (controle na mão) · " \
            % ("desligar" if _casa.esta_ligado("sala_tv")
            else "ligar") \
            + "F devolve o controle · mover levanta"
    elif _sentado_em != "" \
            and _mirada == "objeto:controle_sala" \
            and _item_na_mao() == "":
        texto = "E — pegar o controle sem levantar · " \
            + "mover levanta"
    elif _sentado_em == "cadeira_escritorio" and _casa \
            and _casa.trabalhando():
        # K43: trabalhando, E/mover levanta (o menu reabre
        # com E no PC, em pe ou sentada de novo)
        texto = "Trabalhando no PC… E levanta"
    elif _sentado_em == "cadeira_escritorio" and _casa \
            and _mirada == "casa:escritorio_pc":
        # K43: ligar/trabalhar sentada, sem precisar levantar
        if _item_na_mao() != "":
            texto = "Mãos ocupadas com %s — pouse ou devolva " \
                % _item_na_mao() + "(F) antes · mover levanta"
        elif _casa.esta_ligado("escritorio_pc"):
            texto = "E — menu do PC sentada " \
                + "(Trabalhar / Sair) · mover levanta"
        else:
            texto = "E — ligar o PC sentada · mover levanta"
    elif _sentado_em != "":
        texto = _rotina.prompt_sentada(_sentado_em) \
            if _rotina else ""
        if texto == "":
            texto = "E — levantar do %s" % \
                _pecas[_sentado_em]["nome"].to_lower()
    elif _preparando:
        texto = "Bebendo o café…"
    elif _casa and _casa.usando_vaso():
        texto = "E — levantar do vaso e dar descarga"
    elif _posicionando != "":
        texto = "Posicionando: %s · %s · R/Q gira · E/clique coloca · Esc volta sem mover · F devolve · I sai" % [
            _pecas[_posicionando]["nome"],
            "verde = cabe" if _fantasma_valido else
            ("sem linha de visão" if _fantasma_sem_visao
            else "vermelho = não cabe")]
    elif _prompt_folha_com_item() != "":
        # Correcao C5: folha/porta com item na mao
        texto = _prompt_folha_com_item()
    elif _rotina and _rotina.carregando() != "":
        texto = _rotina.prompt_carregando(_mirada)
    elif _cozinha and _cozinha.carregando() != "":
        texto = _cozinha.prompt_carregando()
    elif _casa and _casa.carregando() != "":
        if _casa.carregando() == "controle_sala" \
                and _mirada == "casa:sala_tv":
            texto = "E/clique — %s a TV (controle na mão) · " \
                % ("desligar" if _casa.esta_ligado("sala_tv")
                else "ligar") \
                + ("F devolve o controle pra mesa de centro"
                if _pecas["mesa_centro"]["colocada"] else
                "mesa de centro fora da sala: F não devolve")
        else:
            texto = _casa.prompt_carregando()
    elif _carregando != "":
        var p: Dictionary = _pecas[_carregando]
        texto = "Carregando: %s%s · E solta · R/Q gira · F devolve" % [
            p["nome"], " (pesada, devagar)" if p["pesada"] else ""]
    elif _mirada.begins_with("peca:"):
        var id_mirada := _mirada.trim_prefix("peca:")
        var p: Dictionary = _pecas[id_mirada]
        if _filho.sentado_em == id_mirada:
            texto = "Filho sentado no %s, balançando as pernas" % \
                p["nome"].to_lower()
        elif _modo_inventario \
                and _motivo_nao_mover_peca(id_mirada, false) != "":
            # prompt honesto: nao promete pegar o que o guarda
            # vai recusar (em uso, ocupado, objeto em cima)
            texto = "%s — %s" % [p["nome"],
                _motivo_nao_mover_peca(id_mirada, false)]
        elif _modo_inventario:
            texto = "E — pegar %s%s · F — devolver · I sai do modo" % [
                p["nome"], " (pesada)" if p["pesada"] else ""]
            if id_mirada == "rack_tv":
                texto += " · parte baixa do rack move; " \
                    + "a TV é só com o controle"
            if id_mirada == "microondas" \
                    and _cafe_pronto_no_micro():
                texto += " · café pronto dentro"
        elif _cama_perto(id_mirada):
            texto = "E — deitar na cama"
        elif _assento_perto(id_mirada):
            texto = "E — sentar no %s" % p["nome"].to_lower()
        elif id_mirada == "microondas" \
                and _cafe_pronto_no_micro():
            texto = "Micro-ondas — café pronto dentro! " \
                + "Abra a porta e pegue a xícara"
        else:
            texto = "%s — I (modo inventário) para pegar/mover" \
                % p["nome"]
    elif _mirada.begins_with("cozinha:"):
        var id_cozinha := _mirada.trim_prefix("cozinha:")
        texto = _cozinha.prompt_articulado(id_cozinha)
        if id_cozinha.begins_with("microondas:") \
                and _cafe_pronto_no_micro():
            texto += " · café pronto dentro"
        elif id_cozinha.begins_with("geladeira:") \
                or id_cozinha.begins_with("microondas:"):
            # abrir nao pede inventario; mover a peca, sim (B1):
            # com o modo ativo, mirar o corpo (nao a porta) pega
            texto += " · mirar o corpo + E move" \
                if _modo_inventario else \
                " · I + mirar o corpo para mover"
    elif _mirada.begins_with("utensilio:"):
        texto = _cozinha.prompt_utensilio(
            _mirada.trim_prefix("utensilio:"))
    elif _mirada == "rotina:prato_mae" and _rotina \
            and ComandoComer.prompt_prato(
                ComandoComer.estado_de(_rotina, self)) != "":
        texto = ComandoComer.prompt_prato(
            ComandoComer.estado_de(_rotina, self))
    elif _mirada.begins_with("rotina:"):
        texto = _rotina.prompt_item(
            _mirada.trim_prefix("rotina:"))
    elif _mirada.begins_with("casa:"):
        var id_casa_prompt := _mirada.trim_prefix("casa:")
        texto = _casa.prompt_interativo(id_casa_prompt)
        if id_casa_prompt == "sala_tv" and _modo_inventario:
            # Correcao B6: a mira alta e a TV; mover o rack e
            # mirando a parte baixa dele
            texto += " · p/ mover o rack, mire a parte baixa dele"
    elif _mirada.begins_with("objeto:"):
        texto = _casa.prompt_objeto(
            _mirada.trim_prefix("objeto:"))
    elif _mirada.begins_with("porta:"):
        var porta: Dictionary = _portas[_mirada.trim_prefix("porta:")]
        texto = "E — %s %s" % ["fechar" if porta["aberta"] else "abrir",
            porta["nome"].to_lower()]
    elif _mirada.begins_with("interruptor:"):
        var comodo := _mirada.trim_prefix("interruptor:")
        texto = "E — %s luz %s" % [
            "apagar" if _luz_acesa[comodo] else "acender",
            NOMES_COMODOS[comodo]]
    elif _mirada == "papel":
        var motivo_papel := _motivo_nao_abrir_inventario()
        texto = motivo_papel if motivo_papel != "" \
            else "E — abrir o papel de inventário"
    elif _mirada.begins_with("pedido:") and _pedidos:
        texto = _pedidos.prompt(_mirada.trim_prefix("pedido:"))
    elif _mirada.begins_with("fixo:Bancada") and _perto_bancada():
        texto = _guia_cafe()
    elif _mirada == "fixo:Livro de receitas":
        texto = "E — abrir o livro de receitas"
    elif _mirada.begins_with("fixo:"):
        texto = "%s — fixo da casa, não sai do lugar" % \
            _mirada.trim_prefix("fixo:")
    elif _pedidos and _pedidos.prompt_proximidade() != "":
        # Fase J1: perto do filho, E troca a roupa dele
        texto = _pedidos.prompt_proximidade()
    elif _modo_inventario:
        # indicador do modo quando nada esta na mira
        texto = "Modo inventário — câmera livre: WASD voa · " \
            + "mouse olha · mire um móvel (E pega · F " \
            + "devolve) · I sai do modo"
    # Correcao B6: indicador persistente do modo no prompt
    if _modo_inventario and texto != "" \
            and not texto.begins_with("📋"):
        texto = "📋 " + texto
    _definir_prompt(texto)
    _prompt.visible = texto != ""
    _atualizar_ponto_mira(texto)


## K46: ponto de mira le o mesmo estado do prompt/fantasma
## no centro da tela, onde o olho ja esta: "+" verde = E
## faz/pega/pousa, vermelho = nao cabe/nao pega agora,
## ciano = alvo so de olhar, "·" branco = nada no alcance.
## Mesmo label de sempre (0 draw call novo); touch le igual.
func _atualizar_ponto_mira(texto: String) -> void:
    if not _mira_label or _modo_menu:
        return
    _mira_label.visible = true
    var estado := -1
    if texto.contains("vermelho = não cabe") \
            and not texto.begins_with("E"):
        estado = 2
    elif texto.begins_with("E") or texto.contains("E —") \
            or texto.contains("E/clique") \
            or texto.contains("verde = cabe"):
        estado = 1
    elif _posicionando != "":
        estado = 1 if _fantasma_valido else 2
    elif _rotina and _rotina.carregando() != "":
        estado = 1 if _rotina.fantasma_valido() else 2
    elif _cozinha and _cozinha.carregando() != "":
        estado = 1 if _cozinha.fantasma_valido() else 2
    elif _casa and _casa.carregando() != "":
        estado = 1 if _casa.fantasma_valido() else 2
    elif _mirada != "":
        estado = _destaque_estado
    match estado:
        1:
            _mira_label.text = "+"
            _mira_label.add_theme_font_size_override(
                "font_size", 30)
            _mira_label.add_theme_color_override(
                "font_color", Color(0.35, 1.0, 0.5, 0.95))
        2:
            _mira_label.text = "+"
            _mira_label.add_theme_font_size_override(
                "font_size", 30)
            _mira_label.add_theme_color_override(
                "font_color", Color(1.0, 0.35, 0.35, 0.95))
        0:
            _mira_label.text = "+"
            _mira_label.add_theme_font_size_override(
                "font_size", 26)
            _mira_label.add_theme_color_override(
                "font_color", Color(0.45, 0.9, 1.0, 0.8))
        _:
            _mira_label.text = "·"
            _mira_label.add_theme_font_size_override(
                "font_size", 34)
            _mira_label.add_theme_color_override(
                "font_color", Color(1, 1, 1, 0.55))

func _avisar(texto: String) -> void:
    if not _prompt:
        return
    _definir_prompt(texto)
    # aviso com painel aberto nao vaza atras do vidro;
    # ao fechar, a mira recalcula o prompt contextual
    _prompt.visible = not _painel_hud_aberto()
    _aviso_ate = Time.get_ticks_msec() / 1000.0 + 2.2

## ---------- sentar / preparar bebida (animacoes da mae) ----------
func _assento_perto(id: String) -> bool:
    for prefixo in ASSENTOS:
        if id.begins_with(prefixo):
            var centro: Vector3 = (_pecas[id]["no"] as Node3D) \
                .global_position
            var d := _jogador.global_position - centro
            d.y = 0.0
            return _pecas[id]["colocada"] \
                and d.length() <= DISTANCIA_SENTAR
    return false

## Senta a mae no assento: origem no centro da peca (recuo do
## ASSENTOS) ELEVADA p/ o bumbum pousar no tampo (altura real
## medida - CONTATO_SENTAR_MAE; antes a origem ficava no chao e
## ela afundava no sofa/cadeiras). A elevacao acompanha a
## transicao Stand_To_Sit. E ou mover levanta e volta.
func _sentar(id: String) -> bool:
    if _modal_aberto():
        return false
    if _sentado_em != "":
        # ja sentada: re-sentar substituiria o sentar atual e o
        # animacao_cancelada limparia o estado novo; E/mover
        # levanta primeiro
        return false
    # Ressalva Fase D: evento chamando _sentar sobre estado
    # incompativel recusa sem quebrar o estado atual
    # (telefone/preparando/bocejo/roupa sao acoes substituiveis:
    # sentar cancela e restaura, como o fechamento B/C provou)
    if _deitada_em != "" \
            or (_casa and _casa.usando_vaso()):
        return false
    if _logica and _logica.no_colo():
        _avisar("Com o filho no colo não dá pra sentar — "
            + "a ação põe ele no chão")
        return false
    if _filho.sentado_em == id:
        _avisar("O filho está sentado aí, balançando as pernas")
        return false
    if _filho.has_method("assento_alvo") \
            and _filho.assento_alvo() == id:
        _avisar("O filho está a caminho dessa cadeira")
        return false
    if _visita and _visita.has_method("assento_reservado") \
            and _visita.assento_reservado() == id:
        _avisar("A visita está usando esse assento")
        return false
    var p: Dictionary = _pecas[id]
    var no: Node3D = p["no"]
    var frente_local: Vector3 = Vector3(1, 0, 0)
    var recuo := 0.0
    var altura_assento := 0.50
    for prefixo in ASSENTOS:
        if id.begins_with(prefixo):
            frente_local = ASSENTOS[prefixo][0]
            recuo = float(ASSENTOS[prefixo][1])
            altura_assento = float(ASSENTOS[prefixo][2])
    var frente := Basis(Vector3.UP, float(p["yaw"])) * frente_local
    _pos_antes_sentar = _jogador.global_position
    _sentado_em = id
    var assento := no.global_position + frente * recuo
    var origem_y := maxf(altura_assento - CONTATO_SENTAR_MAE, 0.0)
    assento.y = 0.0
    _jogador.ir_para(assento, assento + frente * 2.0
        + Vector3(0.0, 0.9, 0.0))
    (_jogador.get_node("Colisao") as CollisionShape3D).disabled = true
    _jogador.tocar_animacao(&"sentar")
    if _sentar_tween:
        _sentar_tween.kill()
    _sentar_tween = create_tween()
    _sentar_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
    _sentar_tween.tween_interval(0.55)
    _sentar_tween.tween_property(_jogador, "global_position:y",
        origem_y, 1.65).set_trans(Tween.TRANS_SINE) \
        .set_ease(Tween.EASE_IN_OUT)
    _registrar_interacao()
    _avisar("Sentada no %s — E levanta" % p["nome"].to_lower())
    _atualizar_prompt()
    return true

func _levantar(instantaneo := false) -> void:
    if _sentar_tween:
        _sentar_tween.kill()
        _sentar_tween = null
    if instantaneo or _sentado_em == "":
        _jogador.parar_animacao()  # sinal restaura posicao/colisao
        return
    # desce a origem de volta ao chao antes de restaurar a posicao
    _sentar_tween = create_tween()
    _sentar_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
    _sentar_tween.tween_property(_jogador, "global_position:y",
        _pos_antes_sentar.y, 0.45).set_trans(Tween.TRANS_SINE) \
        .set_ease(Tween.EASE_IN_OUT)
    _sentar_tween.tween_callback(_jogador.parar_animacao)

## ---------- deitar na cama (abertura do dia, 06:02) ----------
## Cobertor drapeado gerado no Blender (mae_deitar.py), filho do
## no da cama_casal: acompanha mover/girar a peca, escondido ate
## ela deitar. Desliza do pe da cama ate a cintura na transicao.
func _criar_cobertor() -> void:
    var cena: PackedScene = load("res://assets/cobertor_cama.glb")
    if cena == null or not _pecas.has("cama_casal"):
        return
    _cobertor = cena.instantiate()
    _cobertor.name = "CobertorDeitar"
    _cobertor.visible = false
    (_pecas["cama_casal"]["no"] as Node3D).add_child(_cobertor)
    # cobertor do filho: mesma malha comprimida p/ o lado oeste,
    # 1,2 cm acima p/ nao brigar com o da mae
    _cobertor_filho = cena.instantiate()
    _cobertor_filho.name = "CobertorFilho"
    _cobertor_filho.visible = false
    _cobertor_filho.scale = Vector3(0.52, 1.0, 0.92)
    _cobertor_filho.position = Vector3(-0.38, 0.012, 0.10)
    (_pecas["cama_casal"]["no"] as Node3D).add_child(_cobertor_filho)

func _cama_perto(id: String) -> bool:
    if id != "cama_casal" or not _pecas[id]["colocada"]:
        return false
    var centro: Vector3 = (_pecas[id]["no"] as Node3D).global_position
    var d := _jogador.global_position - centro
    d.y = 0.0
    return d.length() <= 2.1

## Posiciona a mae p/ deitar: origem no centro da cama encarando
## leste (camera de 3a pessoa do lado oeste enquadra a cama;
## cabeca ao norte no travesseiro leste, ver mae_deitar.py).
func _posicionar_deitada() -> void:
    var p: Dictionary = _pecas["cama_casal"]
    var centro: Vector3 = (p["no"] as Node3D).global_position
    centro.y = 0.0
    var leste: Vector3 = Basis(Vector3.UP, float(p["yaw"])) \
        * Vector3.RIGHT
    _jogador.ir_para(centro, centro + leste * 2.0
        + Vector3(0.0, -0.55, 0.0))
    _jogador.modelo.rotation.y = float(p["yaw"]) - _jogador._yaw
    _jogador.definir_deitada(true, float(p["yaw"]))

func _deitar() -> void:
    if _modal_aberto():
        return
    if _deitada_em != "":
        return
    # Ressalva Fase D: deitar por evento sobre estado
    # incompativel recusa (sentada/vaso/telefone/preparando)
    if _sentado_em != "" or _preparando or _telefone_ativo \
            or (_casa and (_casa.usando_vaso()
            or _casa.trocando_roupa())):
        return
    # Correcao B2: cama fora da casa/carregando/posicionando
    # ou maos ocupadas aborta (bocejo terminou, ela nao deita
    # no vazio nem carregando movel)
    if not _pecas["cama_casal"]["colocada"] \
            or _carregando == "cama_casal" \
            or _posicionando == "cama_casal":
        _avisar("A cama não está no lugar pra deitar")
        return
    var na_mao := _item_na_mao()
    if na_mao != "":
        _avisar("Mãos ocupadas com %s — pouse ou devolva (F) "
            % na_mao + "antes de deitar")
        return
    _deitada_em = "cama_casal"
    _levantando = false
    _deitar_geracao += 1
    var geracao := _deitar_geracao
    _posicionar_deitada()
    if not _jogador.terceira_pessoa:
        # 1a pessoa: cabeca no travesseiro olhando p/ o teto
        _jogador._pitch = deg_to_rad(65.0)
        _jogador.pivo.rotation.x = _jogador._pitch
    (_jogador.get_node("Colisao") as CollisionShape3D).disabled = true
    _jogador.set_exaustao(maxf(_jogador.nivel_exaustao, 0.55))
    _jogador.tocar_animacao(&"deitar", true)  # transicao -> loop
    if _cobertor:
        if _cobertor_tween:
            _cobertor_tween.kill()
        _cobertor.visible = true
        _cobertor.position = Vector3(0.0, 0.0, 0.55)  # no pe
        _cobertor_tween = create_tween()
        _cobertor_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
        _cobertor_tween.tween_interval(0.8)
        _cobertor_tween.tween_property(_cobertor, "position:z",
            0.0, 1.5).set_trans(Tween.TRANS_SINE) \
            .set_ease(Tween.EASE_IN_OUT)
    # filho vem dormir ao lado (lado oeste) pelo grafo de pontos
    var cama: Dictionary = _pecas["cama_casal"]
    var centro_cama: Vector3 = (cama["no"] as Node3D).global_position
    _filho.ir_dormir(centro_cama, float(cama["yaw"]))
    if _cobertor_filho:
        _cobertor_filho.visible = true
    _registrar_interacao()
    _avisar("Deitada — o filho vem dormir ao lado · E levanta")
    _atualizar_prompt()
    # terminada a transicao, o rosto apaga: exausta (olho fechado,
    # sem piscar por cima)
    await get_tree().create_timer(2.5, false).timeout
    if geracao == _deitar_geracao and _deitada_em != "" \
            and not _levantando:
        _jogador.set_expressao(&"exausta")

func _levantar_da_cama() -> void:
    if _deitada_em == "" or _levantando:
        return
    _levantando = true
    _deitar_geracao += 1
    # Fase D abertura: ela levanta quietinha antes das ~06:00
    # e o filho continua dormindo ao lado (logica acorda ele)
    if not (_logica and _logica.filho_continua_dormindo()):
        _filho.acordar()
    if _cobertor_filho:
        _cobertor_filho.visible = false
    _jogador.set_expressao(&"cansada")
    if _cobertor:
        if _cobertor_tween:
            _cobertor_tween.kill()
        _cobertor_tween = create_tween()
        _cobertor_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
        _cobertor_tween.tween_property(_cobertor, "position:z",
            0.55, 1.1).set_trans(Tween.TRANS_SINE) \
            .set_ease(Tween.EASE_IN_OUT)
        _cobertor_tween.tween_callback(
            func() -> void: _cobertor.visible = false)
    _jogador.tocar_animacao(&"levantar_transicao")
    _avisar("Levantando…")
    _atualizar_prompt()

## Assentos livres p/ o filho sentar EM LUGAR ALTO (pedido do
## Lukas: a animacao sentar_cadeira so funciona com as pernas
## balancando, nunca no chao). Devolve [{id, nome, posicao
## (origem final), frente (mundo), altura_assento, prioridade}]
## ordenado por prioridade: peca colocada na area dele
## (sala/cozinha/corredor), sem a mae sentada nela, sem o gato
## em cima e com o ponto de aproximacao (frente do assento)
## livre de outro movel. Movel movido p/ lugar apertado sai da
## lista e ele espera em pe (nunca senta no chao).
## para_filho_comer=true e o caminho do filho chamado pra
## cadeira dele (sentar_em/_acao_sentar com assento_id): a
## cadeira reservada pelo prato servido continua livre PRA
## ELE. Pra todo o resto (ronda do filho, visita) ela sai da
## lista com prato servido/chamado, assim como qualquer
## assento que o filho ou a visita ja estejam usando/a
## caminho (Correcao C1: visita nao senta sobreposta a ele).
func assentos_para_filho(para_filho_comer := false) -> Array:
    var lista: Array = []
    for id in _ordem_pecas:
        var p: Dictionary = _pecas[id]
        if not p["colocada"] or _sentado_em == id:
            continue
        if _filho.sentado_em == id:
            continue
        if _filho.has_method("assento_alvo") \
                and _filho.assento_alvo() == id \
                and not para_filho_comer:
            continue
        if _visita and _visita.has_method("assento_reservado") \
                and _visita.assento_reservado() == id:
            continue
        if _rotina and _rotina.cadeira_filho_reservada() \
                and id == _rotina.CADEIRA_FILHO \
                and not para_filho_comer:
            continue
        var dados: Array = []
        for prefixo in ASSENTOS:
            if id.begins_with(prefixo):
                dados = ASSENTOS[prefixo]
        if dados.is_empty():
            continue
        var frente: Vector3 = Basis(Vector3.UP,
            float(p["yaw"])) * (dados[0] as Vector3)
        var lateral := Vector3.UP.cross(frente)
        var centro: Vector3 = (p["no"] as Node3D).global_position
        var posicao := centro + frente * float(dados[3]) \
            + lateral * float(dados[4])
        posicao.y = 0.0
        var planta := Vector2(posicao.x, -posicao.z)
        if planta.x < 0.3 or planta.x > 5.3 or planta.y < 0.3 \
                or planta.y > 5.8:
            continue  # fora da area dele (quartos/banheiro)
        # cadeira de jantar: a frente e a mesa, chega por tras
        # (Fase C9: filho senta na cadeira dele pra comer)
        var sinal_aproximacao := -1.0 \
            if id.begins_with("cadeira_jantar") else 1.0
        var aproximacao := posicao \
            + frente * 0.62 * sinal_aproximacao
        var planta_ap := Vector2(aproximacao.x, -aproximacao.z)
        if planta_ap.x < 0.25 or planta_ap.x > 5.35 \
                or planta_ap.y < 0.25 or planta_ap.y > 5.85:
            continue
        # gato so ocupa o assento se estiver EM CIMA do movel:
        # no chao atras da cadeira (sala_centro 2,25/3,05 fica a
        # 0,43 da cadeira_jantar_2) ele nao pode zerar a lista --
        # com a mae no sofa a visita ficava sem onde sentar
        # (regressao Onda 3, 2026-12-27). Distancia na PLANTA:
        # posicao.y e 0 (origem no chao), entao a distancia 3D
        # punia a altura -- gato dormindo no sofa (y~0,56) nunca
        # bloqueava o assento dele
        if _gato and _gato.global_position.y > 0.25 \
                and Vector2(_gato.global_position.x,
                    _gato.global_position.z).distance_to(
                    Vector2(posicao.x, posicao.z)) < 0.55:
            continue
        if _jogador.global_position.distance_to(aproximacao) < 0.45 \
                and _sentado_em == "":
            continue  # mae parada bem na frente do assento
        var livre := true
        for outro_id in _pecas:
            if outro_id == id or not _pecas[outro_id]["colocada"] \
                    or float(_pecas[outro_id]["base_atual"]) > 0.5:
                continue
            var no_outro: Node3D = _pecas[outro_id]["no"]
            if _ponto_em_poligono(
                    Vector2(aproximacao.x, aproximacao.z),
                    _cantos_peca(outro_id, no_outro.global_position,
                    _pecas[outro_id]["yaw"]), 0.20):
                livre = false
        if not livre:
            continue
        lista.append({"id": id, "nome": p["nome"],
            "posicao": posicao, "frente": frente,
            "altura_assento": float(dados[2]),
            "prioridade": int(dados[5]),
            "aproximacao": aproximacao})
    lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return int(a["prioridade"]) < int(b["prioridade"]))
    return lista

func _perto_bancada() -> bool:
    var centro := B(4.10, 4.90, 0.0)
    var d := _jogador.global_position - centro
    d.y = 0.0
    return d.length() <= 1.9

## Ajuste 4 + K44: proximo passo do cafe, ensinado no
## prompt da bancada/caixa (sem atalho de bebida do nada).
## A ordem mora na rotina (passo_cafe): xicara pousada ->
## pegar a caixa -> acucar -> micro-ondas -> beber.
func _guia_cafe() -> String:
    if _rotina:
        return _rotina.passo_cafe()
    return "Café: pegue uma xícara limpa no armário " \
        + "alto, pouse na bancada → pegue a caixa de " \
        + "café → açúcar → micro-ondas"


## Beber o cafe pronto (E/clique; T vai pelo canal da
## logica): copo fica sujo na mao e so aqui o K37 paga.
func _beber_cafe() -> void:
    if not (_rotina and _rotina.beber_cafe()):
        _avisar(_rotina.ultimo_motivo() if _rotina
            else _guia_cafe())
        return
    _cafe_concluido_seq += 1
    _jogador.tocar_animacao(&"preparar_bebida")
    _registrar_interacao()
    _avisar("Bebendo o café…")
    _atualizar_prompt()

## Restaura o estado de sentada (posicao de antes, capsula
## religada, tween morto, trabalho do PC encerrado).
## Idempotente: parar_animacao emite cancelada E terminada, e
## a substituicao por outra acao emite so cancelada -- os
## dois caminhos passam por aqui e o segundo vira no-op.
func _restaurar_apos_sentar() -> bool:
    var restaurou := false
    if _sentado_em != "":
        _sentado_em = ""
        if _sentar_tween:
            _sentar_tween.kill()
            _sentar_tween = null
        (_jogador.get_node("Colisao") as CollisionShape3D) \
            .disabled = false
        _jogador.global_position = _pos_antes_sentar
        _jogador.velocity = Vector3.ZERO
        restaurou = true
    if _casa and _casa.trabalhando():
        _casa.encerrar_trabalho()
        _avisar("Parou de trabalhar — E no PC abre o menu")
        restaurou = true
    return restaurou

## Fim de acao (E, mover ou gesto que acabou): se estava sentada,
## volta pra posicao de antes com a capsula religada.
func _ao_animacao_terminada(nome: StringName) -> void:
    if nome == &"falar_telefone":
        _telefone_ativo = false
        _atualizar_prompt()
        return
    if nome == &"bocejo" and _bocejando_para_cama:
        _bocejando_para_cama = false
        _deitar()
        return
    if nome == &"nao_filho":
        _jogador.set_expressao_por_exaustao(
            _jogador.nivel_exaustao)
    if nome == &"deitar" and _deitada_em != "" and not _levantando:
        _levantar_da_cama()  # tentar mover levanta da cama
        return
    if nome == &"levantar_transicao" and _deitada_em != "":
        # de pe ao lado leste da cama, encarando a cama
        var p: Dictionary = _pecas[_deitada_em]
        var centro: Vector3 = (p["no"] as Node3D).global_position
        centro.y = 0.0
        var base := Basis(Vector3.UP, float(p["yaw"]))
        var de_pe := centro + base * Vector3(0.98, 0.0, 0.24)
        _jogador.encerrar_acao_imediato()
        _jogador.definir_deitada(false)
        _jogador.ir_para(de_pe, centro + Vector3(0.0, 0.95, 0.0))
        (_jogador.get_node("Colisao") as CollisionShape3D) \
            .disabled = false
        _jogador.velocity = Vector3.ZERO
        _jogador.set_exaustao(0.0)  # dormiu: rosto e marcha novos
        if _cobertor:
            if _cobertor_tween:
                _cobertor_tween.kill()
            _cobertor.visible = false
        _deitada_em = ""
        _levantando = false
        _atualizar_prompt()
        return
    if nome in [&"sentar", &"sentar_transicao"]:
        # normalmente ja restaurado no cancelada (parar emite
        # os dois); aqui e a rede p/ fim sem cancelamento
        _restaurar_apos_sentar()
    if nome == &"preparar_bebida":
        # gesto de beber: o pagamento foi no E/T, nao aqui
        _preparando = false
    _atualizar_prompt()

func _pegar(id: String) -> bool:
    # Correcoes B2/C3: bocejo, deitada, filho dormindo na
    # cama, maos ocupadas, gente no assento e peca em uso
    # pela rotina recusam com aviso (antes so rotina na mao
    # e sentado eram guardados)
    var motivo := _motivo_nao_mover_peca(id, false)
    if motivo != "":
        _avisar("%s não sai agora: %s"
            % [_pecas[id]["nome"], motivo])
        return false
    _registrar_interacao()
    Audio.efeito("selecionar_moveis")
    _carregando = id
    _yaw = _pecas[id]["yaw"]
    _pecas[id]["forma"].disabled = true
    _aplicar_overlay(id, _mat_destaque)
    _jogador.fator_velocidade = 0.45 if _pecas[id]["pesada"] else 0.75
    if not _pecas[id]["pesada"]:
        _ao_pegar_objeto(id)
    _atualizar_prompt()
    return true

func _seguir_carregada() -> void:
    var p: Dictionary = _pecas[_carregando]
    var no: Node3D = p["no"]
    var col: Array = p["col"]
    var frente := -_jogador.global_transform.basis.z
    frente.y = 0.0
    frente = frente.normalized()
    var dist := clampf(maxf(col[0], col[1]) * 0.5 + 0.85, 1.05, 2.3)
    var alvo := _jogador.global_position + frente * dist
    alvo.y = 0.12 + (_altura_apoio(_carregando, alvo, _yaw)
        if p["apoio"] else p["altura_base"])
    alvo.x = clampf(alvo.x, 0.3, 9.7)
    alvo.z = clampf(alvo.z, -5.7, -0.3)
    # parede/movel entre jogador e alvo: para antes do obstaculo
    var peito := _jogador.global_position + Vector3(0.0, 1.1, 0.0)
    var consulta := PhysicsRayQueryParameters3D.create(
        peito, alvo + Vector3(0.0, 0.5, 0.0))
    consulta.collision_mask = 5
    consulta.exclude = [_jogador.get_rid(), p["corpo"].get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(consulta)
    if not hit.is_empty():
        var recuo: Vector3 = hit["position"] - frente * 0.45
        alvo.x = recuo.x
        alvo.z = recuo.z
    no.global_position = no.global_position.lerp(alvo, 0.35)
    no.rotation.y = lerp_angle(no.rotation.y, _yaw, 0.35)

func _cantos_peca(id: String, centro: Vector3, yaw: float) -> Array:
    var p: Dictionary = _pecas[id]
    var col: Array = p["col"]
    var offset: Vector2 = p["offset"]
    var hx: float = col[0] * 0.5
    var hz: float = col[1] * 0.5
    var cantos: Array = []
    for s in [Vector2(-hx, -hz), Vector2(hx, -hz),
            Vector2(hx, hz), Vector2(-hx, hz)]:
        var local := Vector2(s.x + offset.x, s.y - offset.y)
        cantos.append(Vector2(centro.x, centro.z) + local.rotated(-yaw))
    return cantos

func _poligonos_cruzam(a: Array, b: Array) -> bool:
    for pol in [a, b]:
        for i in pol.size():
            var aresta: Vector2 = pol[(i + 1) % pol.size()] - pol[i]
            var eixo := Vector2(-aresta.y, aresta.x).normalized()
            var min_a := 1e9
            var max_a := -1e9
            var min_b := 1e9
            var max_b := -1e9
            for v in a:
                var d: float = v.dot(eixo)
                min_a = minf(min_a, d)
                max_a = maxf(max_a, d)
            for v in b:
                var d: float = v.dot(eixo)
                min_b = minf(min_b, d)
                max_b = maxf(max_b, d)
            if max_a < min_b + 0.02 or max_b < min_a + 0.02:
                return false
    return true

## Altura do tampo sob a peca de apoio se ela couber inteira nele
## (suporte fixo ou peca colocada); 0 = chao.
func _altura_apoio(id: String, centro: Vector3, yaw: float) -> float:
    var cantos := _cantos_peca(id, centro, yaw)
    var melhor := 0.0
    for sup in SUPORTES:
        var dentro := true
        for c in cantos:
            var y_planta: float = -c.y
            if c.x < sup[0] + 0.01 or c.x > sup[2] - 0.01 \
                    or y_planta < sup[1] + 0.01 or y_planta > sup[3] - 0.01:
                dentro = false
        if dentro:
            melhor = maxf(melhor, float(sup[4]))
    for outro_id in _pecas:
        if outro_id == id or not _pecas[outro_id]["colocada"]:
            continue
        var topo := -1.0
        for prefixo in SUPERFICIE_PECA:
            if outro_id.begins_with(prefixo):
                topo = float(SUPERFICIE_PECA[prefixo])
        if topo < 0.0:
            continue
        var outro: Dictionary = _pecas[outro_id]
        var cantos_outro := _cantos_peca(outro_id,
            (outro["no"] as Node3D).global_position, outro["yaw"])
        var xs := [cantos_outro[0].x, cantos_outro[1].x,
            cantos_outro[2].x, cantos_outro[3].x]
        var zs := [cantos_outro[0].y, cantos_outro[1].y,
            cantos_outro[2].y, cantos_outro[3].y]
        var dentro2 := true
        for c in cantos:
            if c.x < xs.min() + 0.01 or c.x > xs.max() - 0.01 \
                    or c.y < zs.min() + 0.01 or c.y > zs.max() - 0.01:
                dentro2 = false
        if dentro2:
            melhor = maxf(melhor, topo)
    return melhor

## Centro sobre um suporte mas sem caber inteiro = invalido (nao flutua
## metade fora da bancada nem cai pro chao atraves dela).
func _sobre_suporte_sem_caber(id: String, centro: Vector3) -> bool:
    if centro.y > 0.2:
        return false
    for sup in SUPORTES:
        var y_planta := -centro.z
        if centro.x > sup[0] and centro.x < sup[2] \
                and y_planta > sup[1] and y_planta < sup[3]:
            return true
    return false

func _ponto_em_poligono(ponto: Vector2, pol: Array, margem: float) -> bool:
    var dentro := true
    for i in pol.size():
        var a: Vector2 = pol[i]
        var b: Vector2 = pol[(i + 1) % pol.size()]
        var ab := b - a
        var t := clampf((ponto - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
        if ponto.distance_to(a + ab * t) < margem:
            return true
        if ab.cross(ponto - a) < 0.0:
            dentro = false
    return dentro

## Segmento (planta XZ da Godot) varrido por folha/gaveta cruza
## algum movel colocado com sobreposicao de altura? Devolve o id
## do movel ou "". Usado p/ porta nao abrir atraves de movel/mae.
func segmento_bloqueado(de: Vector2, para: Vector2, margem: float,
        altura_min: float, altura_max: float,
        ignorar_peca := "") -> String:
    for id in _pecas:
        if id == ignorar_peca or not _pecas[id]["colocada"]:
            continue
        var p: Dictionary = _pecas[id]
        var base := float(p["base_atual"])
        var topo := base + float(p["col"][2])
        if topo < altura_min + 0.03 or base > altura_max - 0.03:
            continue
        var pol := _cantos_peca(id,
            (p["no"] as Node3D).global_position, p["yaw"])
        var passos := maxi(2, int(de.distance_to(para) / 0.04))
        for i in range(passos + 1):
            var ponto := de.lerp(para, float(i) / passos)
            if _ponto_em_poligono(ponto, pol, margem):
                return id
    return ""

## Arco de abertura de porta (dobradica, direcao fechada local,
## comprimento da folha, delta de yaw) cruza movel colocado?
func arco_bloqueado(dobradica: Vector3, dir_fechada: Vector2,
        comprimento: float, delta_yaw: float, altura_min: float,
        altura_max: float, ignorar_peca := "",
        yaw_base := 0.0) -> String:
    var origem := Vector2(dobradica.x, dobradica.z)
    for i in range(1, 13):
        var dir := dir_fechada.rotated(
            -(yaw_base + delta_yaw * float(i) / 12.0))
        var bloqueador := segmento_bloqueado(origem,
            origem + dir * comprimento, 0.015, altura_min,
            altura_max, ignorar_peca)
        if bloqueador != "":
            return bloqueador
    return ""

func _posicao_valida(id: String, centro: Vector3, yaw: float) -> bool:
    var cantos := _cantos_peca(id, centro, yaw)
    # nao nasce em cima do jogador (senao ele fica preso na peca)
    if centro.y < 0.5 and _ponto_em_poligono(
            Vector2(_jogador.global_position.x,
            _jogador.global_position.z), cantos, 0.30):
        return false
    # nem em cima do filho (ele ficaria preso dentro da peca)
    if centro.y < 0.5 and _filho and _ponto_em_poligono(
            Vector2(_filho.global_position.x,
            _filho.global_position.z), cantos, 0.26):
        return false
    # nem em cima da visita (ela nao tem colisao propria)
    if centro.y < 0.5 and _visita and _visita.ativo() \
            and _visita.npc_no() and _ponto_em_poligono(
            Vector2(_visita.npc_no().global_position.x,
            _visita.npc_no().global_position.z), cantos, 0.26):
        return false
    for c in cantos:
        if c.x < 0.12 or c.x > 9.88 or c.y < -5.88 or c.y > -0.12:
            return false
    if _pecas[id]["apoio"] and _sobre_suporte_sem_caber(id, centro):
        return false
    for aabb in _caixas_godot:
        if aabb.position.y > 1.6:
            continue
        # peca assentada num tampo nao colide com o proprio suporte
        if centro.y > 0.2 and aabb.end.y <= centro.y + 0.02:
            continue
        var caixa := [
            Vector2(aabb.position.x, aabb.position.z),
            Vector2(aabb.end.x, aabb.position.z),
            Vector2(aabb.end.x, aabb.end.z),
            Vector2(aabb.position.x, aabb.end.z),
        ]
        if _poligonos_cruzam(cantos, caixa):
            return false
    for outro_id in _pecas:
        if outro_id == id or not _pecas[outro_id]["colocada"]:
            continue
        if outro_id == _carregando:
            continue
        var outro: Dictionary = _pecas[outro_id]
        var no: Node3D = outro["no"]
        # niveis diferentes (micro-ondas sobre a mesa) nao colidem
        if centro.y >= no.global_position.y + float(outro["altura_peca"]) - 0.02 \
                or no.global_position.y >= centro.y \
                + float(_pecas[id]["altura_peca"]) - 0.02:
            continue
        if _poligonos_cruzam(cantos,
                _cantos_peca(outro_id, no.global_position, outro["yaw"])):
            return false
    return true

func _tentar_soltar() -> void:
    var id := _carregando
    var no: Node3D = _pecas[id]["no"]
    var centro := no.global_position
    centro.y = _altura_apoio(id, centro, _yaw) \
        if _pecas[id]["apoio"] else _pecas[id]["altura_base"]
    var para_jogador := _jogador.global_position - centro
    para_jogador.y = 0.0
    para_jogador = para_jogador.normalized()
    var lado := Vector3(-para_jogador.z, 0.0, para_jogador.x)
    var tentativas := [Vector3.ZERO]
    for passo in [0.15, 0.3, 0.45, 0.6]:
        tentativas.append(para_jogador * passo)
        tentativas.append(lado * passo)
        tentativas.append(-lado * passo)
    for delta in tentativas:
        var candidato: Vector3 = centro + delta
        if _pecas[id]["apoio"]:
            candidato.y = _altura_apoio(id, candidato, _yaw)
        if _posicao_valida(id, candidato, _yaw):
            no.global_position = candidato
            no.rotation.y = _yaw
            _pecas[id]["yaw"] = _yaw
            _pecas[id]["base_atual"] = candidato.y
            _pecas[id]["forma"].disabled = false
            _aplicar_overlay(id, null)
            _carregando = ""
            _jogador.fator_velocidade = 1.0
            Audio.efeito("confirme", -4.0)
            _registrar_interacao()
            _atualizar_prompt()
            return
    _avisar("Sem espaço aqui — afaste-se da parede ou de outro móvel (F devolve)")

# ---------- gato preto: 4 rotinas em ronda (gato_npc.gd) ----------
## R1 parado na sala/senta no corredor, R2 sobe na mesa, no
## sofa e nas bancadas e desce, R3 segue a crianca, R4 segue a
## mae. O main so liga as referencias: mae, filho, estado das
## portas e onde estao sofa/mesa (topos acompanham a peca).
func _soltar_gato() -> void:
    _gato = $GatoPreto
    _gato.mae = _jogador
    _gato.filho = _filho
    _gato.porta_aberta = func(id: String) -> bool:
        return _portas.has(id) and bool(_portas[id]["aberta"])
    _gato.info_peca = _info_peca_gato
    _filho.gato = _gato
    # K20: filho le as mesmas portas que o gato (nao abre)
    _filho.porta_aberta = _gato.porta_aberta

func _info_peca_gato(id: String) -> Dictionary:
    if not _pecas.has(id):
        return {"colocada": false}
    var p: Dictionary = _pecas[id]
    var pos: Vector3 = (p["no"] as Node3D).global_position
    return {"colocada": bool(p["colocada"]),
        "planta": Vector2(pos.x, -pos.z),
        "yaw": float(p["yaw"]), "base": float(p["base_atual"])}

# ---------- salvar / carregar layout (F6 / F9) ----------
## Guarda pecas colocadas, portas e luzes em user:// (JSON).
## A casa nasce mobiliada; carregar um layout vazio esvazia.
## Fase E: o save da campanha reaproveita o layout F6/F9
## (pecas, portas, luzes) como dicionario, sem arquivo solto.
func dados_layout() -> Dictionary:
    var pecas_salvas: Array = []
    for id in _ordem_pecas:
        var p: Dictionary = _pecas[id]
        if not p["colocada"]:
            continue
        var pos: Vector3 = (p["no"] as Node3D).global_position
        pecas_salvas.append({"id": id, "x": pos.x, "y": -pos.z,
            "base": pos.y, "yaw": p["yaw"]})
    var portas_salvas := {}
    for id in _portas:
        portas_salvas[id] = _portas[id]["aberta"]
    return {"versao": 1, "pecas": pecas_salvas,
        "portas": portas_salvas, "luzes": _luz_acesa.duplicate()}


func salvar_layout(caminho := "user://layout_apartamento.json") -> bool:
    var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
    if arquivo == null:
        return false
    arquivo.store_string(JSON.stringify(dados_layout(), "  "))
    return true

## Correcao B4: carregar layout nao teleporta peca ocupada.
## Mae sentada/deitada, filho sentado/dormindo/a caminho,
## visita em assento, objeto em cima da peca ou peca em uso
## pela rotina recusam o carregamento INTEIRO com aviso
## (nada muda pela metade). Decisao registrada: F6/F9 fora
## do modo inventario e excecao intencional de sistema
## (save/load, nao arrumar movel a mao) -- mas os guardas de
## ocupacao valem igual dentro e fora do modo.
## Fechamento B/C: comida no micro-ondas recusa o F9 mesmo
## com o micro continuando no layout -- a comida nao e filha
## do no da peca, entao teleportar o micro deixava ela
## flutuando cozinhando no lugar antigo. Tire a comida antes
## (mesmo aviso de peca em uso do mover/devolver).
func carregar_layout(caminho := "user://layout_apartamento.json") -> bool:
    _motivo_layout = ""
    if not FileAccess.file_exists(caminho):
        return false
    var dados: Variant = JSON.parse_string(
        FileAccess.get_file_as_string(caminho))
    if not (dados is Dictionary):
        return false
    return aplicar_dados_layout(dados)


## Aplica o layout (guardas de ocupacao do F9). forcar=true
## e o caminho do save da campanha: o estado preso ja foi
## limpo antes (limpar_estado_para_novo_dia) e a rotina e
## restaurada depois, entao nada teleporta ocupado.
func aplicar_dados_layout(dados: Dictionary,
        forcar := false) -> bool:
    _motivo_layout = ""
    if not forcar:
        if _sentado_em != "" or _deitada_em != "":
            _motivo_layout = "Layout não carregou: ela está %s — " \
                % ("deitada" if _deitada_em != "" else "sentada") \
                + "levanta primeiro (E)"
            return false
        if _filho.sentado_em != "" or _filho.esta_dormindo() \
                or _filho.fase_dormir() != "" \
                or (_filho.has_method("assento_alvo")
                and _filho.assento_alvo() != ""):
            _motivo_layout = "Layout não carregou: o filho está " \
                + "sentado/dormindo/a caminho de um assento"
            return false
        if _visita and _visita.has_method("assento_reservado") \
                and _visita.assento_reservado() != "":
            _motivo_layout = "Layout não carregou: a visita está " \
                + "usando um assento"
            return false
        if _rotina:
            var micro_em_uso: String = _rotina.motivo_peca_em_uso(
                "microondas", false)
            if micro_em_uso != "":
                _motivo_layout = "Layout não carregou: %s" \
                    % micro_em_uso
                return false
        var ids_salvas := {}
        for item_salvo in dados.get("pecas", []):
            ids_salvas[item_salvo.get("id", "")] = true
        for id in _ordem_pecas:
            # peca que continua no layout teleporta com o que
            # esta em cima/dentro QUANDO e filho da peca (louca
            # na mesa acompanha; comida no micro nao e filha e
            # ja recusou acima); peca que SUMIRIA com objeto em
            # cima ou em uso pela rotina recusa (sumiria junto)
            if _pecas[id]["colocada"] and _carregando != id \
                    and not ids_salvas.has(id):
                var motivo := _motivo_nao_mover_peca(id, true, true)
                if motivo != "":
                    _motivo_layout = "Layout não carregou: %s — %s" \
                        % [_pecas[id]["nome"], motivo]
                    return false
        # peca salva nao nasce em cima de mae/filho/visita
        for item in dados.get("pecas", []):
            var id_salva: String = item.get("id", "")
            if not _pecas.has(id_salva):
                continue
            var centro := B(float(item["x"]), float(item["y"]),
                float(item.get("base",
                _pecas[id_salva]["altura_base"])))
            if centro.y >= 0.5:
                continue
            var cantos := _cantos_peca(id_salva, centro,
                float(item.get("yaw", 0.0)))
            var pessoas := [_jogador.global_position,
                _filho.global_position]
            if _visita and _visita.ativo() and _visita.npc_no():
                pessoas.append(_visita.npc_no().global_position)
            for pessoa in pessoas:
                if _ponto_em_poligono(
                        Vector2(pessoa.x, pessoa.z), cantos, 0.26):
                    _motivo_layout = "Layout não carregou: %s " \
                        % _pecas[id_salva]["nome"] \
                        + "nasceria em cima de alguém"
                    return false
    if _carregando != "":
        _devolver(_carregando)
    if _posicionando != "":
        _cancelar_posicionamento(false)
    for id in _ordem_pecas:
        if _pecas[id]["colocada"]:
            # direto, sem _devolver: a pre-checagem acima ja
            # garantiu que nenhuma peca esta ocupada/em uso;
            # maos ocupadas/telefone nao travam o load
            _pecas[id]["colocada"] = false
            _pecas[id]["forma"].disabled = true
            (_pecas[id]["no"] as Node3D).visible = false
            _aplicar_overlay(id, null)
    for item in dados.get("pecas", []):
        var id: String = item.get("id", "")
        if not _pecas.has(id):
            continue
        var p: Dictionary = _pecas[id]
        var no: Node3D = p["no"]
        no.position = B(float(item["x"]), float(item["y"]),
            float(item.get("base", p["altura_base"])))
        no.rotation.y = float(item.get("yaw", 0.0))
        no.visible = true
        p["yaw"] = no.rotation.y
        p["base_atual"] = no.position.y
        p["colocada"] = true
        p["forma"].disabled = false
        _aplicar_overlay(id, null)
    for id in dados.get("portas", {}):
        if _portas.has(id):
            _portas[id]["aberta"] = bool(dados["portas"][id])
            (_portas[id]["pivo"] as Node3D).rotation.y = \
                float(_portas[id]["aberto"]) if _portas[id]["aberta"] else 0.0
    for comodo in dados.get("luzes", {}):
        _definir_luz(comodo, bool(dados["luzes"][comodo]))
    _registrar_interacao()
    return true

# ---------- HUD ----------
func _criar_hud() -> void:
    # HUD nova (hud_nova.gd): barra inferior de vidro +
    # relogio em pilula + paineis retrateis + touch +
    # indicador "H — guia" transparente no canto.
    # Ajuste 1: aqui so ficam mira e o prompt contextual;
    # titulo/legenda de comodo e caixa de ajuda NAO sao
    # criados (guia so aparece apertando H).
    _hud_nova = HudNova.new()
    _hud_nova.name = "HudNova"
    add_child(_hud_nova)
    _hud_nova.setup(self)
    var camada := CanvasLayer.new()
    camada.layer = 3
    add_child(camada)
    # K46: mesmo ponto de mira de sempre (0 draw call novo),
    # agora com estado: "·" branco sem alvo, "+" verde =
    # E faz/pega/pousa, vermelho = nao cabe/nao pega agora,
    # ciano = so olhando. Touch usa o mesmo alvo/ponto.
    var mira := Label.new()
    mira.text = "·"
    mira.set_anchors_preset(Control.PRESET_CENTER)
    mira.position = Vector2(-20, -24)
    mira.size = Vector2(40, 40)
    mira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mira.add_theme_font_size_override("font_size", 34)
    mira.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.55))
    mira.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    mira.add_theme_constant_override("shadow_offset_x", 1)
    mira.add_theme_constant_override("shadow_offset_y", 1)
    camada.add_child(mira)
    _mira_label = mira
    mira.visible = not _modo_menu
    # prompt E/aviso: fileira unica acima da barra
    # (barra topo a -122; prompt -196..-156, respiro limpo).
    # Secundario (T/R/M) mora a -238, um por vez
    # (_arbitrar_prompts).
    # Correcao visual: caixa larga (1180 de 1280, margem de
    # 50 de cada lado) com quebra de linha -- prompt longo
    # de "carregando" nao estoura mais a borda da tela;
    # _definir_prompt reduz a fonte e usa a 2a linha
    # (-196..-132, ainda acima da barra) quando precisa.
    _prompt = _rotulo_hud(camada, -196, 23, Color(0.75, 0.95, 1.0))
    # offsets relativos a ancora central (position.x aqui
    # descontaria a ancora e jogaria a caixa p/ a esquerda)
    _prompt.offset_left = -590
    _prompt.offset_right = 590
    _prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _prompt.clip_text = true
    _prompt.vertical_alignment = VERTICAL_ALIGNMENT_TOP


## Botoes da barra inferior / touch (hud_nova.gd chama).
func _alternar_inventario_hud() -> void:
    if _inventario.visible:
        _fechar_inventario()
    elif _modo_inventario:
        _desativar_modo_inventario()
    else:
        _abrir_inventario()


func _alternar_celular_hud() -> void:
    if _fase_a and _fase_a.alternar_celular():
        _celular_interativo = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _avisar("Celular — só o que fazer · C/Esc guarda")
    elif _fase_a:
        _fechar_celular()


## Touch/controle nao tem mouse pra capturar: o gate de
## mouse capturado do _unhandled_input nao pode engolir a
## acao injetada nesses dispositivos (era o bug do mobile:
## tocar mirava, mas a funcao nunca executava).
func _dispositivo_sem_mouse() -> bool:
    if _hud_nova and _hud_nova.modo_touch():
        return true
    if _hud_nova and _hud_nova.get("_controles"):
        return _hud_nova._controles.dispositivo_atual() \
            != "teclado"
    return false


## Botao de acao touch: confirma a acao selecionada pela
## mira/contexto (botao unico, controles_sistema). Sem
## _apertar_tecla: ele captura o mouse, o que no Android
## quebra o toque seguinte.
func _acao_touch() -> void:
    if _posicionando != "":
        _confirmar_posicionamento()
        return
    if _hud_nova and _hud_nova.get("_controles"):
        _hud_nova._controles.confirmar_acao()
        return
    var tecla := KEY_E
    if not _cam_livre and _logica and _logica.ativo \
            and _logica.prompt_visivel():
        tecla = KEY_T
    _apertar_tecla(tecla)


func caixa_save_pausa() -> VBoxContainer:
    return _caixa_save_pausa


func _rotulo_hud(camada: CanvasLayer, y: float, fonte: int,
        cor: Color) -> Label:
    var rotulo := Label.new()
    rotulo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    rotulo.position = Vector2(-420, y)
    rotulo.size = Vector2(840, 40)
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.add_theme_font_size_override("font_size", fonte)
    rotulo.add_theme_color_override("font_color", cor)
    rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
    rotulo.add_theme_constant_override("shadow_offset_x", 1)
    rotulo.add_theme_constant_override("shadow_offset_y", 1)
    rotulo.visible = false
    camada.add_child(rotulo)
    return rotulo

## Comodo atual e so estado/sinal: nada aparece na tela
## ao trocar de comodo (Ajuste 1).
func _atualizar_comodo_atual() -> void:
    if not _jogador:
        return
    var achou := ""
    var melhor := 1e9
    for p in PONTOS:
        var pos: Vector2 = p["pos"]
        var d := Vector2(_jogador.global_position.x - pos.x,
            _jogador.global_position.z + pos.y).length()
        if d < float(p["raio"]) and d < melhor:
            melhor = d
            achou = p["nome"]
    if achou != _ponto_atual:
        _ponto_atual = achou
        comodo_mudou.emit(achou)


## Algum painel esta aberto sobre a cena? Prompt nao
## vaza atras de painel (Ajuste 1): some enquanto aberto
## e volta sozinho ao fechar (mira/logica recalculam).
func _painel_hud_aberto() -> bool:
    if _pausa and _pausa.visible:
        return true
    if _inventario and _inventario.visible:
        return true
    if _hud_nova and (_hud_nova.status_visivel()
            or _hud_nova.celular_visivel()
            or _hud_nova.ajuda_visivel()):
        return true
    if _leitura_aberta():
        return true
    if _logica and _logica.ativo:
        var trabalho = _logica.get("_trabalho_painel")
        if trabalho and trabalho.visible:
            return true
    if _casa and _casa.menu_pc_aberto():
        return true
    if _pedidos and _pedidos.ui_aberta():
        return true
    if _logica:
        var historia = _logica.get("_ritual_noite")
        if historia and historia.has_method("album_aberto") \
                and historia.album_aberto():
            return true
    return false


## Prompts secundarios na ordem de prioridade: T da
## logica (e a acao do botao touch), R brinquedo/roupa,
## M dancar. Todos na mesma fileira (-238).
func _prompts_secundarios() -> Array:
    var lista: Array = []
    if _logica:
        var pt = _logica.get("_prompt_logica")
        if pt:
            lista.append(pt)
    if _fase_a:
        var brinq = _fase_a.brinquedos_roupa()
        if brinq and brinq.get("_prompt"):
            lista.append(brinq.get("_prompt"))
        var tv = _fase_a.tv_danca_desenho()
        if tv and tv.get("_prompt"):
            lista.append(tv.get("_prompt"))
    return lista


## Um prompt secundario por vez + nada atras de painel.
## Chamado todo frame pela HUD nova com prioridade alta
## (depois dos modulos atualizarem os textos).
func _arbitrar_prompts() -> void:
    if _painel_hud_aberto():
        if _prompt:
            _prompt.visible = false
        for rotulo in _prompts_secundarios():
            rotulo.visible = false
        return
    var ja_tem := false
    for rotulo in _prompts_secundarios():
        if rotulo.visible and rotulo.text != "":
            if ja_tem:
                rotulo.visible = false
            else:
                ja_tem = true


# ---------- validacao ----------
func _contar_colocadas() -> int:
    var n := 0
    for id in _pecas:
        if _pecas[id]["colocada"]:
            n += 1
    return n

func _validar() -> void:
    var meshes_visiveis := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D and (no as MeshInstance3D).is_visible_in_tree():
            meshes_visiveis += 1
        pilha.append_array(no.get_children())
    print("APTO_OK meshes_visiveis=", meshes_visiveis,
        " pecas_no_inventario=", _pecas.size(),
        " pecas_colocadas=", _contar_colocadas(),
        " portas=", _portas.size(), " comodos_com_luz=", _luzes.size())
    var mobiliada_ok: bool = _contar_colocadas() == LAYOUT_INICIAL.size() \
        and _pecas["sofa"]["colocada"] and _pecas["rack_tv"]["colocada"] \
        and _pecas["geladeira"]["colocada"] \
        and _pecas["microondas"]["colocada"] \
        and absf(float(_pecas["microondas"]["base_atual"]) - 0.96) < 0.03 \
        and _pecas["cama_casal"]["colocada"] \
        and _pecas["escrivaninha"]["colocada"] \
        and _pecas["cadeira_escritorio"]["colocada"] \
        and _pecas["planta_q2"]["colocada"] \
        and not _pecas["planta_2"]["colocada"] \
        and not _pecas["cama_solteiro"]["colocada"]
    print("TESTE_CASA_MOBILIADA colocadas=", _contar_colocadas(),
        " microondas_base=", _pecas["microondas"]["base_atual"], " ",
        "OK" if mobiliada_ok else "FALHOU")
    # caixa do inventario nasce escondida; so abre com E no papel ou I
    var inicio_ok: bool = not _inventario.visible and _papel_usado \
        and _papel_raiz == null
    print("TESTE_INICIO_SEM_CAIXA_INVENTARIO inventario_visivel=",
        _inventario.visible, " caixa_inicial_removida=", _papel_usado,
        " ", "OK" if inicio_ok else "FALHOU")
    _testar_cenario_jogo()
    _testar_expressao_mae()
    _testar_expressao_filho()
    await _testar_visoes()  # avaliacao J: sem await era corrida
    _testar_animacoes()
    _testar_animacoes_novas()
    _testar_deitar()
    _testar_retarget()
    _testar_acoes_polimento()
    _testar_filho_presenca()
    _testar_animacoes_filho()
    _testar_pose_bracos()
    _testar_assentos_colisoes()
    _testar_interruptores()
    _testar_banheiro()
    _testar_passagens()
    _testar_geometria_portas()
    _testar_rotas("mobiliada")
    _testar_cozinha_interativa()
    _testar_casa_interativa()
    _testar_assentos_contato()
    _testar_auditoria_espacial()
    _testar_fase_a()
    await _testar_hud()
    await _testar_ajuste1()
    await _testar_ajuste2()
    _testar_ajuste3()
    await _testar_ajuste4()
    await _testar_ajuste5()
    await _testar_k46_snap()
    await _testar_k45_receitas()
    await _testar_k47_inventario()
    _testar_audio()
    _testar_fase_f()
    _testar_fase_g()
    _testar_fase_h()
    _testar_fase_i()
    # Fase J e assincrona (fade/taxi): no --validar puro roda aqui;
    # na suite --teste-interacao roda no fim da sequencia (sem
    # disputar a cena com B-E)
    var args_j := OS.get_cmdline_user_args()
    if args_j.has("--validar") \
            and not args_j.has("--teste-interacao"):
        # await + quit: sem isso o --validar puro terminava os
        # checks (82 OK, J3 por ultimo) e o processo ficava rodando
        # o jogo pra sempre (travamento de 13 min do Agente B,
        # sequencia 28; pre-existente, main.gd intocado por A/B)
        await _testar_fase_j()
        print("TESTE_VALIDAR_FIM")
        get_tree().quit()

## Regressao dos 5 bugs do playtest do Lukas (2026-12-27):
## 1) lavar louca do armario na pia (limpa/servida/suja, com o
##    filho por perto) e guardar de volta; 2) mesa nasce vazia;
## 3) vaso/chuveiro com o som do Lukas (gerado removido);
## 4) visita contorna o sofa;
## 5) camera 3a pessoa perto/sobre o ombro.
func _testar_bugfix_2026_12_27() -> void:
    _montar_layout_video()
    # 2) mesa vazia, mesa colocada
    var mesa_vazia: bool = _cozinha.ids_utensilios().is_empty() \
        and _pecas["mesa_jantar"]["colocada"]
    var pilha_mesa: Array = [_pecas["mesa_jantar"]["no"]]
    while not pilha_mesa.is_empty():
        var parte: Node = pilha_mesa.pop_back()
        if parte is MeshInstance3D \
                and (parte as MeshInstance3D).visible:
            for marca in ["Ceramica", "Vidro", "Agua", "Maca",
                    "Laranja", "Limao", "Pera"]:
                if String(parte.name).contains(marca):
                    mesa_vazia = false
        pilha_mesa.append_array(parte.get_children())
    # 3) vaso/chuveiro com som do Lukas (chuveiro.ogg
    # derivado da chuva dele/descarga.wav; o gerado segue
    # removido), interacao intacta. chuveiro_tocando segue
    # a presenca do arquivo: arquivo ausente = nao toca,
    # sem quebrar a interacao.
    # encenacao: agua do banheiro desligada antes (check
    # anterior pode deixar torneira/chuveiro ligados e o
    # alternar vira desligar -- suite completa, 2026-12-29)
    if _casa.esta_ligado("banheiro_chuveiro"):
        _casa.alternar("banheiro_chuveiro", true)
    if _casa.esta_ligado("banheiro_torneira"):
        _casa.alternar("banheiro_torneira", true)
    var sem_som: bool = Audio.som_vaso_chuveiro_ligado() \
        and _casa.alternar("banheiro_chuveiro", true) \
        and _casa.esta_ligado("banheiro_chuveiro") \
        and Audio.chuveiro_tocando() \
            == Audio.tem_som("chuveiro") \
        and _casa.alternar("banheiro_chuveiro", true) \
        and not Audio.agua_tocando()
    var descargas_antes: int = Audio.descarga_vezes()
    Audio.descarga()
    sem_som = sem_som \
        and Audio.descarga_vezes() == descargas_antes + 1
    # 1) louca do armario na pia: prato limpo, copo, talher
    _rotina.colocar_em("prato_mae", "pia",
        Vector3(1.75, 0.80, -5.55))
    _rotina.item("prato_mae")["estado"] = "limpo"
    _rotina.colocar_em("copo_mae", "pia",
        Vector3(1.55, 0.80, -5.45))
    _rotina.colocar_em("talher_filho", "pia",
        Vector3(1.95, 0.80, -5.65))
    var contagem: int = _logica._pratos_sujos_na_pia()
    var nec_antes: Dictionary = _logica.filho_nec.duplicate()
    for k in _logica.filho_nec:
        _logica.filho_nec[k] = 10.0
    _logica._canal.clear()
    _jogador.definir_visao(false, true)
    _jogador.ir_para(Vector3(1.75, 0.05, -4.80),
        Vector3(1.75, 0.8, -5.55))
    # filho colado nela: o T na pia tem que ser lavar, nao colo
    _filho.ir_para_ponto(Vector2(2.45, 4.85), Vector2(1.75, 5.55))
    var acao: Dictionary = _logica._acao_contextual()
    var t_lava: bool = String(acao.get("tipo", "")) \
        == "lavar_pratos"
    var lavados: int = _logica._lavar_pratos()
    var lavou: bool = contagem >= 3 and lavados >= 3 \
        and _logica._pratos_sujos_na_pia() == 0 \
        and _rotina.estado_item("prato_mae") == "limpo" \
        and _rotina.local_item("prato_mae") == "bancada" \
        and _rotina.local_item("copo_mae") == "bancada"
    # guardar: pega do escorredor e mira o armario alto aberto
    for porta_alto in ["armario_alto:Pivo_Porta_Esquerda",
            "armario_alto:Pivo_Porta_Direita"]:
        if not _cozinha.esta_aberto(porta_alto):
            _cozinha.alternar(porta_alto, true)
    var item_prato: Dictionary = _rotina.item("prato_mae")
    var centro_origem: Vector3 = (item_prato["origem_pai"]
        as Node3D).global_transform \
        * (item_prato["origem_transform"] as Transform3D).origin
    var guardou: bool = _rotina.pegar("prato_mae")
    _jogador.ir_para(Vector3(centro_origem.x, 0.05, -4.80),
        centro_origem)
    await get_tree().physics_frame
    await get_tree().physics_frame
    _rotina.atualizar_fantasma()
    guardou = guardou and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "armario_alto" \
        and _rotina.interagir_carregando("") \
        and _rotina.local_item("prato_mae") == "armario_alto"
    for id in ["copo_mae", "talher_filho"]:
        if _rotina.pegar(id):
            _rotina.devolver()
    for porta_alto in ["armario_alto:Pivo_Porta_Esquerda",
            "armario_alto:Pivo_Porta_Direita"]:
        if _cozinha.esta_aberto(porta_alto):
            _cozinha.alternar(porta_alto, true)
    _logica.filho_nec = nec_antes
    # 4) rotas da visita nao cruzam o sofa (amostra os trechos)
    var sofa_no: Node3D = _pecas["sofa"]["no"]
    var sofa_centro := Vector2(sofa_no.global_position.x,
        -sofa_no.global_position.z)
    var sofa_meia := Vector2(
        float(_pecas["sofa"]["col"][0]) * 0.5 + 0.02,
        float(_pecas["sofa"]["col"][1]) * 0.5 + 0.02)
    # sofa +0,25 p/ frente (pre-Lista 4): o antigo ponto
    # (1,86, 1,48) caiu DENTRO do sofa -- origem/destino
    # dentro do obstaculo nao tem rota que nao cruze.
    # Pares pelos pontos reais da ronda da visita.
    var pares := [
        [Vector2(0.32, 1.05), Vector2(2.10, 1.85)],
        [Vector2(0.70, 3.00), Vector2(3.55, 2.55)],
        [Vector2(3.55, 2.55), Vector2(0.32, 1.05)],
        [Vector2(3.55, 0.70), Vector2(0.32, 1.05)],
        [Vector2(0.32, 1.05), Vector2(3.55, 2.55)],
    ]
    var contorna := true
    var contorna_debug := []
    for par in pares:
        var rota: Array = _visita.planejar_rota(par[0], par[1])
        var de: Vector2 = par[0]
        for para in rota:
            var passos := maxi(1,
                int(de.distance_to(para) / 0.05))
            for i in range(1, passos):
                var ponto: Vector2 = de.lerp(para,
                    float(i) / float(passos))
                if absf(ponto.x - sofa_centro.x) < sofa_meia.x \
                        and absf(ponto.y - sofa_centro.y) \
                            < sofa_meia.y:
                    contorna = false
                    contorna_debug.append(
                        [par, rota, ponto])
            de = para
    var conversa_fora: Vector2 = _visita._fora_do_sofa(
        Vector2(0.55, 1.85))
    var conversa_ok: bool = \
        absf(conversa_fora.x - sofa_centro.x) \
            >= sofa_meia.x
    if not conversa_ok:
        contorna_debug.append(
            ["conversa_fora", conversa_fora,
            sofa_centro, sofa_meia])
    contorna = contorna and conversa_ok
    # 4b) sofa ocupado: visita senta na cadeira de jantar
    # chegando por TRAS dela (aproximacao do assento), sem
    # passar pela mesa de jantar nem pela mesa de centro --
    # recalcular posicao+frente punha a rota dentro da mesa
    var sentado_antes: String = _sentado_em
    _sentado_em = "sofa"
    var assentos_antes: Array = assentos_para_filho()
    var cadeira_ok: bool = _visita.tocar_campainha(
        "visita_f1")
    if cadeira_ok:
        # integrada (G7/I6): corpo carrega em segundo plano e
        # nasce na portaria -- espera spawnar e traz p/ a porta
        var espera_spawn := 0.0
        while _visita.npc_no() == null and espera_spawn < 10.0:
            await get_tree().create_timer(0.05).timeout
            espera_spawn += 0.05
        cadeira_ok = _visita.npc_no() != null
    if cadeira_ok:
        _visita.npc_no().global_position = B(0.32, 1.05, 0.0)
        _visita._tentar_sentar()
        var escolhido: String = _visita.assento_reservado()
        var opcao: Dictionary = {}
        for a in assentos_antes:
            if a["id"] == escolhido:
                opcao = a
        cadeira_ok = escolhido.begins_with("cadeira_jantar") \
            and not opcao.is_empty()
        if cadeira_ok:
            var aprox: Vector3 = opcao["aproximacao"]
            var aprox_planta := Vector2(aprox.x, -aprox.z)
            var pos_assento: Vector3 = opcao["posicao"]
            var pos_planta := Vector2(pos_assento.x,
                -pos_assento.z)
            var errado: Vector3 = pos_assento \
                + (opcao["frente"] as Vector3) * 0.62
            var errado_planta := Vector2(errado.x, -errado.z)
            var rota_cadeira: Array = \
                _visita.rota_planejada_atual()
            var passa_aprox := false
            var passa_errado := false
            for p in rota_cadeira:
                if (p as Vector2).distance_to(
                        aprox_planta) < 0.02:
                    passa_aprox = true
                if (p as Vector2).distance_to(
                        errado_planta) < 0.10:
                    passa_errado = true
            cadeira_ok = passa_aprox and not passa_errado \
                and not rota_cadeira.is_empty() \
                and (rota_cadeira[rota_cadeira.size() - 1]
                    as Vector2).distance_to(pos_planta) < 0.02
            # trechos nao cruzam sofa/mesa de centro/mesa de
            # jantar (retangulos do layout, yaw 0)
            for id_obst in ["sofa", "mesa_centro",
                    "mesa_jantar"]:
                var no_obst: Node3D = _pecas[id_obst]["no"]
                var centro_obst := Vector2(
                    no_obst.global_position.x,
                    -no_obst.global_position.z)
                var meia_obst := Vector2(
                    float(_pecas[id_obst]["col"][0]) * 0.5
                        + 0.02,
                    float(_pecas[id_obst]["col"][1]) * 0.5
                        + 0.02)
                var de_c: Vector2 = Vector2(0.32, 1.05)
                for para_c in rota_cadeira:
                    var passos_c := maxi(1, int(
                        de_c.distance_to(para_c) / 0.05))
                    for i_c in range(1, passos_c):
                        var ponto_c: Vector2 = de_c.lerp(
                            para_c,
                            float(i_c) / float(passos_c))
                        if absf(ponto_c.x - centro_obst.x) \
                                < meia_obst.x \
                                and absf(ponto_c.y
                                    - centro_obst.y) \
                                    < meia_obst.y:
                            cadeira_ok = false
                    de_c = para_c
        _visita.cancelar()
    _sentado_em = sentado_antes
    contorna = contorna and cadeira_ok
    # 5) camera 3a perto, fov aberto; 1a intacta ao voltar
    # sem operacao nas maos: com item/gesto o modelo
    # aparece em 1a de proposito (braco do agente B) --
    # estado vazado da suite nao e regressao de camera
    _rotina.devolver()
    _cozinha.devolver()
    _casa.devolver()
    _jogador.parar_animacao()
    # pose/animacao congelada de screenshot/check
    # anterior mantinha _bracos_1a=true p/ sempre
    _jogador.soltar_animacao()
    _atualizar_congelamento_modal()
    _fase_a.definir_celular_visivel(false)
    _celular_interativo = false
    await get_tree().create_timer(0.5).timeout
    _jogador.ir_para(B(2.35, 1.55, 0.15), B(3.55, 1.55, 1.0))
    _jogador.definir_visao(true, true)
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    var dist_h := Vector2(_camera.global_position.x
        - _jogador.global_position.x,
        _camera.global_position.z
        - _jogador.global_position.z).length()
    var camera_etapas := {}
    camera_etapas["dist"] = dist_h > 1.05 and dist_h < 1.85
    camera_etapas["fov3a"] = _camera.fov > 75.0
    camera_etapas["modelo_visivel"] = \
        (_jogador.get_node("Modelo") as Node3D).visible
    var camera_ok: bool = camera_etapas["dist"] \
        and camera_etapas["fov3a"] \
        and camera_etapas["modelo_visivel"]
    # encostada na parede oeste olhando p/ leste: o braco
    # encurta (< 0,6) e o modelo some; afastou, ele volta
    _jogador.ir_para(B(0.45, 3.00, 0.15), B(2.0, 3.00, 1.0))
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().process_frame
    var braco_curto: float = _jogador.braco.get_hit_length()
    camera_etapas["braco_curto"] = braco_curto < 0.6
    camera_etapas["modelo_some_parede"] = \
        not (_jogador.get_node("Modelo")
            as Node3D).visible
    camera_ok = camera_ok and camera_etapas["braco_curto"] \
        and camera_etapas["modelo_some_parede"]
    _jogador.ir_para(B(2.35, 1.55, 0.15), B(3.55, 1.55, 1.0))
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().process_frame
    camera_etapas["braco_volta"] = \
        _jogador.braco.get_hit_length() >= 0.6
    camera_etapas["modelo_volta"] = \
        (_jogador.get_node("Modelo") as Node3D).visible
    camera_ok = camera_ok \
        and camera_etapas["braco_volta"] \
        and camera_etapas["modelo_volta"]
    _jogador.definir_visao(false, true)
    camera_etapas["fov1a"] = _camera.fov < 74.0
    camera_etapas["modelo_oculto1a"] = \
        not (_jogador.get_node("Modelo")
            as Node3D).visible
    camera_ok = camera_ok and camera_etapas["fov1a"] \
        and camera_etapas["modelo_oculto1a"]
    if not contorna or not camera_ok:
        print("BUGFIX_DEBUG contorna_debug=",
            contorna_debug, " sofa_centro=", sofa_centro,
            " sofa_meia=", sofa_meia,
            " camera_etapas=", camera_etapas,
            " fov=", _camera.fov,
            " braco=", _jogador.braco.get_hit_length(),
            " item_mao=", _item_na_mao(),
            " bracos_1a=", _jogador.get("_bracos_1a"),
            " pose_contexto=",
            _jogador._pose_do_contexto(),
            " pose_manual=", _jogador.get("_pose_manual"),
            " acao=", _jogador.animacao_atual(),
            " pose_bracos=", _jogador.pose_bracos_estado(),
            " pausado=", get_tree().paused,
            " modal=", _modal_aberto(),
            " anim_congelada=",
            _jogador.get("_animacao_congelada"),
            " sentado=", _sentado_em,
            " deitada=", _deitada_em)
    var ok: bool = mesa_vazia and sem_som and t_lava and lavou \
        and guardou and contorna and camera_ok
    print("TESTE_BUGFIX_2026_12_27 mesa_vazia=", mesa_vazia,
        " som_lukas_vaso_chuveiro=", sem_som,
        " t_lava_com_filho_perto=", t_lava, " lavou=", lavou,
        " guardou_armario=", guardou,
        " visita_contorna_sofa=", contorna,
        " visita_cadeira_por_tras=", cadeira_ok,
        " camera_3a_perto=", camera_ok,
        " dist_camera=", snappedf(dist_h, 0.01),
        " braco_parede=", snappedf(braco_curto, 0.01), " ",
        "OK" if ok else "FALHOU")

## Casa interativa (refino 2026-12-26): banheiro (armario de
## espelho, gaveta, tampa do vaso, torneira, chuveiro com agua e
## som do Lukas), guarda-roupa do quarto (2 portas + trocar a roupa
## da mae entre 6 cores/padroes), escritorio (PC e luminaria),
## sala (TV + 4 objetos pegaveis da mesa de centro) e filho
## dormindo na cama de casal ao lado da mae.
func _testar_casa_interativa() -> void:
    var ids: Array = _casa.ids_interativos()
    var objetos: Array = _casa.ids_objetos()
    var banheiro_ok: bool = ids.size() == 12 and objetos.size() == 4
    for id in ["banheiro_espelho", "banheiro_gaveta",
            "banheiro_tampa_vaso", "banheiro_porta_box"]:
        banheiro_ok = banheiro_ok and _casa.alternar(id, true) \
            and _casa.esta_ligado(id) and _casa.alternar(id, true) \
            and not _casa.esta_ligado(id)
    # pia com torneira.ogg e chuveiro com chuveiro.ogg
    # (chuva do Lukas filtrada) em loop (2026-12-28; gerado
    # removido) -- interacao intacta, cada um segue a
    # presenca do seu arquivo e desligar um nao derruba o
    # outro
    var tem_torneira: bool = Audio.tem_som("torneira")
    var tem_chuveiro: bool = Audio.tem_som("chuveiro")
    var agua_ok: bool = _casa.alternar("banheiro_torneira", true) \
        and _casa.esta_ligado("banheiro_torneira") \
        and Audio.agua_tocando() == tem_torneira \
        and not Audio.chuveiro_tocando() \
        and _casa.alternar("banheiro_chuveiro", true) \
        and _casa.esta_ligado("banheiro_chuveiro") \
        and Audio.chuveiro_tocando() == tem_chuveiro \
        and Audio.agua_tocando() \
            == (tem_torneira or tem_chuveiro) \
        and Audio.som_vaso_chuveiro_ligado() \
        and _casa.alternar("banheiro_chuveiro", true) \
        and not Audio.chuveiro_tocando() \
        and Audio.agua_tocando() == tem_torneira \
        and _casa.alternar("banheiro_torneira", true) \
        and not Audio.agua_tocando()
    var guarda_ok: bool = _casa.alternar(
            "guarda_roupa_porta_sul", true) \
        and _casa.alternar("guarda_roupa_porta_norte", true) \
        and _casa.esta_ligado("guarda_roupa_porta_sul")
    var roupas: Array = [_jogador.roupa_atual()]
    for i in 6:
        _casa.alternar("guarda_roupa_roupas", true)
        roupas.append(_jogador.roupa_atual())
    var materiais: Array = _jogador.materiais_modelo()
    var roupa_ok: bool = roupas[0] != roupas[1] \
        and roupas[1] != roupas[2] and roupas[6] == roupas[0] \
        and "Roupa" in materiais and "Cabelo" in materiais \
        and "Pele" in materiais \
        and "Rosto_Textura" in materiais \
        and not "Corpo" in materiais
    _casa.alternar("guarda_roupa_porta_sul", true)
    _casa.alternar("guarda_roupa_porta_norte", true)
    var escritorio_ok: bool = _casa.alternar("escritorio_pc", true) \
        and _casa.esta_ligado("escritorio_pc") \
        and _casa.alternar("escritorio_pc", true) \
        and _casa.alternar("escritorio_luminaria", true) \
        and _casa.alternar("escritorio_luminaria", true) \
        and _pecas["escrivaninha"]["colocada"] \
        and not _pecas["cama_solteiro"]["colocada"]
    var sala_ok: bool = _casa.alternar("sala_tv", true) \
        and _casa.esta_ligado("sala_tv") \
        and _casa.alternar("sala_tv", true)
    for id in objetos:
        sala_ok = sala_ok \
            and _casa.superficie_objeto(id) == "mesa_centro"
    var pegou: bool = _casa.pegar("livro_sala") \
        and _casa.carregando() == "livro_sala"
    var colocou: bool = pegou and _casa.colocar_em("livro_sala",
        "rack_tv", B(4.08, 1.55, 0.613)) \
        and _casa.superficie_objeto("livro_sala") == "rack_tv"
    var devolveu: bool = colocou and _casa.pegar("livro_sala") \
        and _casa.devolver() \
        and _casa.superficie_objeto("livro_sala") == "mesa_centro"
    # filho dormindo na cama de casal (lado oeste)
    var cama: Dictionary = _pecas["cama_casal"]
    var centro: Vector3 = (cama["no"] as Node3D).global_position
    _filho.forcar_dormindo(centro, float(cama["yaw"]))
    var dormindo_partes: Array = [_filho.esta_dormindo(),
        _filho.animacao_atual(), _filho.expressao_atual(),
        (_filho.get_node("Colisao") as CollisionShape3D).disabled,
        snappedf(_filho.global_position.distance_to(centro), 0.001)]
    var dormindo_ok: bool = _filho.esta_dormindo() \
        and _filho.animacao_atual() == &"deitar" \
        and _filho.expressao_atual() == &"sonolento" \
        and (_filho.get_node("Colisao") as CollisionShape3D).disabled \
        and Vector2(_filho.global_position.x - centro.x,
            _filho.global_position.z - centro.z).length() < 0.05
    _filho.acordar()
    var acordando_ok: bool = _filho.fase_dormir() == "levantando" \
        and not _filho.esta_dormindo()
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    var medidas: Dictionary = _casa.medidas()
    print("TESTE_CASA_INTERATIVA interativos=", ids.size(),
        " objetos=", objetos.size(), " banheiro=", banheiro_ok,
        " agua_som=", agua_ok, " guarda_roupa=", guarda_ok,
        " roupas=", roupas, " roupa_ciclo_e_separada=", roupa_ok,
        " materiais=", materiais,
        " escritorio=", escritorio_ok, " sala=", sala_ok,
        " pegou=", pegou, " colocou=", colocou,
        " devolveu=", devolveu, " filho_dormindo=", dormindo_ok,
        " dormindo_partes=", dormindo_partes,
        " acordando=", acordando_ok,
        " triangulos=", medidas["triangulos"], " ",
        "OK" if banheiro_ok and agua_ok and guarda_ok and roupa_ok
        and escritorio_ok and sala_ok and pegou and colocou
        and devolveu and dormindo_ok and acordando_ok else "FALHOU")

## Contato dos assentos: origem elevada = altura real do tampo
## menos o contato do bumbum na animacao (mae 0,285 m medido na
## malha posada; filho 0,245 m). Sem isso a mae afundava.
func _testar_assentos_contato() -> void:
    var linhas: Array = []
    var ok := true
    for prefixo in ASSENTOS:
        var altura := float(ASSENTOS[prefixo][2])
        var origem_mae := altura - CONTATO_SENTAR_MAE
        var origem_filho := altura - 0.245
        linhas.append("%s tampo=%.3f origem_mae=%.3f contato=%.3f "
            % [prefixo, altura, origem_mae,
                origem_mae + CONTATO_SENTAR_MAE]
            + "origem_filho=%.3f" % origem_filho)
        if absf(origem_mae + CONTATO_SENTAR_MAE - altura) > 0.001:
            ok = false
    # mae senta no sofa: origem sobe p/ 0,220 m ao fim da transicao
    _sentar("sofa")
    if _sentar_tween:
        _sentar_tween.custom_step(3.0)
    var sofa_ok: bool = absf(_jogador.global_position.y
        - (0.505 - CONTATO_SENTAR_MAE)) < 0.01
    _levantar(true)
    print("TESTE_ASSENTOS_CONTATO ", " | ".join(linhas),
        " mae_no_sofa_y=", snappedf(_jogador.global_position.y, 0.001),
        " ", "OK" if ok and sofa_ok else "FALHOU")

## Auditoria espacial numerica: moveis colocados nao atravessam
## parede/caixas fixas nem uns aos outros (>2 cm), arcos de
## abertura (cozinha + casa) livres de movel, utensilios/objetos
## pousados na altura da superficie.
func _testar_auditoria_espacial() -> void:
    var problemas: Array = []
    var colocadas: Array = []
    for id in _pecas:
        if _pecas[id]["colocada"]:
            colocadas.append(id)
    for id in colocadas:
        var p: Dictionary = _pecas[id]
        var pol := _cantos_peca(id,
            (p["no"] as Node3D).global_position, p["yaw"])
        for caixa in CAIXAS:
            if float(p["base_atual"]) >= float(caixa[4]) - 0.03:
                continue  # apoiada em cima (micro-ondas)
            var ret: Array = [
                Vector2(caixa[0], -caixa[1]),
                Vector2(caixa[2], -caixa[1]),
                Vector2(caixa[2], -caixa[3]),
                Vector2(caixa[0], -caixa[3])]
            if _poligonos_cruzam(pol, ret):
                problemas.append(id + " x caixa_fixa")
        for outro in colocadas:
            if outro <= id:
                continue
            var q: Dictionary = _pecas[outro]
            var base := maxf(float(p["base_atual"]),
                float(q["base_atual"]))
            var topo := minf(float(p["base_atual"])
                + float(p["col"][2]), float(q["base_atual"])
                + float(q["col"][2]))
            if topo - base < 0.05:
                continue
            var pol2 := _cantos_peca(outro,
                (q["no"] as Node3D).global_position, q["yaw"])
            if _poligonos_cruzam(pol, pol2):
                problemas.append(id + " x " + outro)
    for id in _cozinha._articulados:
        var bloqueador: String = _cozinha._movel_no_caminho(
            _cozinha._articulados[id])
        if bloqueador != "":
            problemas.append("arco " + id + " x " + bloqueador)
    for id in _casa._interativos:
        var bloqueador2: String = _casa._movel_no_caminho(
            _casa._interativos[id])
        if bloqueador2 != "":
            problemas.append("arco " + id + " x " + bloqueador2)
    for id in _casa.ids_objetos():
        var no: Node3D = _casa._objetos[id]["no"]
        var esperado := 0.462
        if absf(no.global_position.y - esperado) > 0.02:
            problemas.append("objeto " + id + " y="
                + str(snappedf(no.global_position.y, 0.001)))
    for id in _cozinha._utensilios:
        var u: Dictionary = _cozinha._utensilios[id]
        if u["superficie"] == "mesa_jantar":
            var no2: Node3D = u["no"]
            if absf(no2.global_position.y - 0.79) > 0.02:
                problemas.append("utensilio " + id + " y="
                    + str(snappedf(no2.global_position.y, 0.001)))
    print("TESTE_AUDITORIA_ESPACIAL colocadas=", colocadas.size(),
        " problemas=", problemas, " ",
        "OK" if problemas.is_empty() else "FALHOU")

## Cozinha interativa: 13 articulados (gavetas, portas de
## armario/pia/forno/geladeira/micro-ondas), mesa de jantar
## NASCENDO VAZIA (2026-12-27: utensilios postos sairam, a
## louca vem do armario pela rotina) e orcamento de tris.
func _testar_cozinha_interativa() -> void:
    var medidas: Dictionary = _cozinha.medidas()
    var gaveta := "gaveteiro:Pivo_Gaveta_1"
    var pivo_gaveta: Node3D = _cozinha._articulados[gaveta]["pivo"]
    var z_fechada := pivo_gaveta.position.z
    _cozinha.alternar(gaveta, true)
    var gaveta_abriu: bool = _cozinha.esta_aberto(gaveta) \
        and pivo_gaveta.position.z > z_fechada + 0.3
    _cozinha.alternar(gaveta, true)
    var forno := "fogao_forno:Pivo_Porta_Forno"
    _cozinha.alternar(forno, true)
    var forno_abriu: bool = _cozinha.esta_aberto(forno)
    _cozinha.alternar(forno, true)
    var articulados_ok: bool = int(medidas["articulados"]) == 13 \
        and gaveta_abriu and forno_abriu \
        and _cozinha._articulados.has(
            "geladeira:Pivo_Porta_Geladeira") \
        and _cozinha._articulados.has(
            "microondas:Pivo_Porta_Microondas")
    print("TESTE_COZINHA_ARTICULADOS total=", medidas["articulados"],
        " gaveta=", gaveta_abriu, " forno=", forno_abriu, " ",
        "OK" if articulados_ok else "FALHOU")
    # mesa nasce vazia: nenhum utensilio posto, mesa colocada
    var mesa_no: Node3D = _pecas["mesa_jantar"]["no"]
    var filhos_utensilio := 0
    for filho in mesa_no.get_children():
        if String(filho.name).begins_with("Utensilio_"):
            filhos_utensilio += 1
    var utensilios_ok: bool = int(medidas["utensilios"]) == 0 \
        and _cozinha.ids_utensilios().is_empty() \
        and filhos_utensilio == 0 \
        and _pecas["mesa_jantar"]["colocada"]
    print("TESTE_COZINHA_UTENSILIOS total=", medidas["utensilios"],
        " mesa_vazia=", filhos_utensilio == 0,
        " mesa_colocada=", _pecas["mesa_jantar"]["colocada"], " ",
        "OK" if utensilios_ok else "FALHOU")
    var peso_ok: bool = int(medidas["triangulos"]) < 18000
    print("TESTE_COZINHA_PESO triangulos_modulos_utensilios=",
        medidas["triangulos"], " orcamento=18000 ",
        "OK" if peso_ok else "FALHOU")

## Cenario como base de jogo: contagem de meshes/triangulos/materiais/
## luzes, acoes do InputMap, camadas e grupos presentes.
func _testar_cenario_jogo() -> void:
    var meshes := 0
    var triangulos := 0
    var materiais := {}
    var luzes := 0
    var luzes_sombra := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            var mi := no as MeshInstance3D
            if mi.is_visible_in_tree():
                meshes += 1
                if mi.mesh:
                    for s in mi.mesh.get_surface_count():
                        var arr := mi.mesh.surface_get_arrays(s)
                        var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
                        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
                        triangulos += (idx.size() if idx.size() > 0
                            else verts.size()) / 3
                        var mat := mi.get_surface_override_material(s)
                        if mat == null:
                            mat = mi.mesh.surface_get_material(s)
                        if mat:
                            materiais[mat.get_rid()] = true
        if no is Light3D:
            luzes += 1
            if (no as Light3D).shadow_enabled:
                luzes_sombra += 1
        pilha.append_array(no.get_children())
    var acoes_ok := true
    for acao in ["mover_frente", "mover_tras", "mover_esquerda",
            "mover_direita", "correr", "interagir", "inventario",
            "devolver", "girar_direita", "girar_esquerda", "luz",
            "ajuda", "celular", "salvar_layout", "carregar_layout",
            "alternar_visao"]:
        if not InputMap.has_action(acao) \
                or InputMap.action_get_events(acao).is_empty():
            acoes_ok = false
    var grupos_ok: bool = get_tree().get_nodes_in_group("portas").size() == 4 \
        and get_tree().get_nodes_in_group("interruptores").size() == 6 \
        and get_tree().get_nodes_in_group("pecas_mobilia").size() == 24 \
        and get_tree().get_nodes_in_group("luzes").size() == 10 \
        and get_tree().get_nodes_in_group("filho_npc").size() == 1
    var camadas_ok: bool = _jogador.collision_layer == 2 \
        and _jogador.collision_mask == 7 \
        and _filho.collision_layer == 2 and _filho.collision_mask == 7
    print("TESTE_CENARIO_JOGO meshes=", meshes, " triangulos=",
        triangulos, " materiais=", materiais.size(), " luzes=", luzes,
        " com_sombra=", luzes_sombra, " acoes=", acoes_ok,
        " grupos=", grupos_ok, " camadas=", camadas_ok, " ",
        "OK" if acoes_ok and grupos_ok and camadas_ok
        and luzes_sombra == 1 and triangulos < 145000 else "FALHOU")
    # teto 145k: cozinha interativa + casa interativa (banheiro,
    # guarda-roupa, escritorio, sala) + escritorio mobiliado;
    # medido 133.540 tris na cena mobiliada em 2026-12-26

## Rosto da mae em textura: surface Rosto_Textura com material
## duplicado por instancia, 10 expressoes trocando uv1_offset
## (coluna/10), piscar automatico voltando para a expressao atual
## e sem piscar sobre exausta. Volta para neutra no fim.
func _testar_expressao_mae() -> void:
    var exp: Node = _jogador.get_node("Expressao")
    var mat: BaseMaterial3D = exp.material_rosto()
    var nomes := [&"neutra", &"cansada", &"exausta", &"preocupada",
        &"triste", &"brava_contida", &"aliviada", &"surpresa",
        &"piscando", &"feliz", &"incentivo"]
    var offsets_ok := mat != null
    for i in nomes.size():
        # K22: 11 celulas, offset coluna/11 e escala 10/11
        if not _jogador.set_expressao(nomes[i]) \
                or absf(exp.uv_offset_atual().x - i / 11.0) > 0.001 \
                or absf(exp.uv_scale_atual().x - 10.0 / 11.0) > 0.001:
            offsets_ok = false
    var invalida_ok: bool = not _jogador.set_expressao(&"inexistente") \
        and _jogador.expressao_atual() == &"incentivo"
    _jogador.set_expressao_por_exaustao(0.1)
    var exaustao_baixa: bool = _jogador.expressao_atual() == &"neutra"
    _jogador.set_expressao_por_exaustao(0.5)
    var exaustao_media: bool = _jogador.expressao_atual() == &"cansada"
    _jogador.set_expressao_por_exaustao(0.9)
    var exaustao_alta: bool = _jogador.expressao_atual() == &"exausta"
    # piscar: entra na celula piscando e volta; sobre exausta nao entra
    exp.definir_piscar_ativo(true)
    exp.piscar_agora()
    var nao_pisca_exausta: bool = not exp.esta_piscando()
    _jogador.set_expressao(&"cansada")
    exp.piscar_agora()
    var piscou: bool = exp.esta_piscando() \
        and absf(exp.uv_offset_atual().x - 8.0 / 11.0) < 0.001
    exp._process(1.0)  # tempo de sobra: termina a piscada
    var voltou: bool = not exp.esta_piscando() \
        and _jogador.expressao_atual() == &"cansada" \
        and absf(exp.uv_offset_atual().x - 1.0 / 11.0) < 0.001
    _jogador.set_exaustao(0.0)
    print("TESTE_EXPRESSAO_MAE material=", mat != null,
        " offsets_11=", offsets_ok, " invalida_recusada=", invalida_ok,
        " exaustao=", exaustao_baixa and exaustao_media and exaustao_alta,
        " piscou_e_voltou=", piscou and voltou,
        " nao_pisca_exausta=", nao_pisca_exausta, " ",
        "OK" if offsets_ok and invalida_ok and exaustao_baixa
            and exaustao_media and exaustao_alta and piscou and voltou
            and nao_pisca_exausta else "FALHOU")

## Rosto do filho em textura: mesmo componente da mae com mapa de
## crianca (10 expressoes), material duplicado proprio (nao vaza
## p/ mae), piscar voltando p/ expressao atual e sem piscar sobre
## sonolento/rindo. Volta para neutra no fim.
func _testar_expressao_filho() -> void:
    var exp: Node = _filho.get_node("Expressao")
    var mat: BaseMaterial3D = exp.material_rosto()
    var mat_mae: BaseMaterial3D = _jogador.get_node("Expressao") \
        .material_rosto()
    var nomes := [&"neutra", &"feliz", &"rindo", &"chorando",
        &"manhoso", &"sonolento", &"surpreso", &"bravo",
        &"aliviado", &"piscando"]
    var offsets_ok := mat != null and mat != mat_mae
    for i in nomes.size():
        if not _filho.set_expressao(nomes[i]) \
                or absf(exp.uv_offset_atual().x - i / 10.0) > 0.001:
            offsets_ok = false
    var invalida_ok: bool = not _filho.set_expressao(&"cansada") \
        and _filho.expressao_atual() == &"piscando"
    exp.definir_piscar_ativo(true)
    _filho.set_expressao(&"sonolento")
    exp.piscar_agora()
    var nao_pisca_sonolento: bool = not exp.esta_piscando()
    _filho.set_expressao(&"manhoso")
    exp.piscar_agora()
    var piscou: bool = exp.esta_piscando() \
        and absf(exp.uv_offset_atual().x - 0.9) < 0.001
    exp._process(1.0)
    var voltou: bool = not exp.esta_piscando() \
        and _filho.expressao_atual() == &"manhoso" \
        and absf(exp.uv_offset_atual().x - 0.4) < 0.001
    _filho.set_expressao(&"neutra")
    print("TESTE_EXPRESSAO_FILHO material=", mat != null,
        " offsets_10=", offsets_ok,
        " invalida_recusada=", invalida_ok,
        " piscou_e_voltou=", piscou and voltou,
        " nao_pisca_sonolento=", nao_pisca_sonolento, " ",
        "OK" if offsets_ok and invalida_ok and piscou and voltou
            and nao_pisca_sonolento else "FALHOU")

## Mae como player: modelo com rig Mixamo presente, primeira pessoa
## com modelo oculto sem operacao (segurando/gesto o braco
## aparece, 2026-12-29) e camera sobre a cabeca, terceira com
## modelo visivel e camera acima/atras (SpringArm). Volta pra
## primeira.
func _testar_visoes() -> void:
    var modelo: Node3D = _jogador.get_node("Modelo")
    var esqueleto: Skeleton3D = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            esqueleto = no
        pilha.append_array(no.get_children())
    var ossos := esqueleto.get_bone_count() if esqueleto else 0
    _jogador.definir_visao(false, true)
    var cabeca := _jogador.global_position + Vector3(0.0, 1.45, 0.0)
    var primeira_ok: bool = (not modelo.visible \
        or _jogador.bracos_primeira_pessoa_ativos()) \
        and _camera.global_position.distance_to(cabeca) < 0.15
    _jogador.definir_visao(true, true)
    # o SpringArm posiciona a camera nos frames seguintes
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    var distancia_h := Vector2(_camera.global_position.x
        - _jogador.global_position.x,
        _camera.global_position.z - _jogador.global_position.z).length()
    # 3a pessoa perto/sobre o ombro desde 2026-12-27 (era
    # 2,35 m atras e atrapalhava a locomocao no apartamento)
    var terceira_ok: bool = modelo.visible \
        and distancia_h > 1.05 and distancia_h < 1.85 \
        and _camera.global_position.y \
            > _jogador.global_position.y + 1.15 \
        and _camera.fov > 75.0
    _jogador.definir_visao(false, true)
    var voltou_ok: bool = not _jogador.terceira_pessoa \
        and (not modelo.visible \
            or _jogador.bracos_primeira_pessoa_ativos()) \
        and _camera.fov < 74.0
    print("TESTE_VISAO ossos=", ossos, " primeira=", primeira_ok,
        " terceira=", terceira_ok, " dist_camera=",
        snappedf(distancia_h, 0.01), " voltou=", voltou_ok, " ",
        "OK" if ossos >= 40 and primeira_ok and terceira_ok
        and voltou_ok else "FALHOU")

## Animacoes da mae: idle/walk do Mixamo embutidas no GLB, em loop,
## walk in-place (sem root motion empurrando o jogador) e mistura
## idle<->walk seguindo a velocidade, com o ciclo acelerando ao
## correr. Volta para idle solto no fim.
func _testar_animacoes() -> void:
    var modelo: Node3D = _jogador.get_node("Modelo")
    var tocador: AnimationPlayer = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            tocador = no
        pilha.append_array(no.get_children())
    var tem_idle := tocador != null and tocador.has_animation("idle")
    var tem_walk := tocador != null and tocador.has_animation("walk")
    var dur_idle := tocador.get_animation("idle").length if tem_idle else 0.0
    var dur_walk := tocador.get_animation("walk").length if tem_walk else 0.0
    var loops_ok: bool = tem_idle and tem_walk \
        and tocador.get_animation("idle").loop_mode \
            == Animation.LOOP_LINEAR \
        and tocador.get_animation("walk").loop_mode \
            == Animation.LOOP_LINEAR
    # root motion: a posicao do quadril no walk so pode oscilar
    # (balanco), nunca avancar de verdade. A trilha vem em unidades
    # do esqueleto (mae anime: armature em escala 0,557), entao o
    # avanco e convertido p/ metros de mundo pela escala global.
    var escala_esqueleto := 1.0
    var pilha_esc: Array = [modelo]
    while not pilha_esc.is_empty():
        var no_esc: Node = pilha_esc.pop_back()
        if no_esc is Skeleton3D:
            escala_esqueleto = (no_esc as Skeleton3D) \
                .global_transform.basis.get_scale().y
        pilha_esc.append_array(no_esc.get_children())
    var avanco := 99.0
    if tem_walk:
        var anim := tocador.get_animation("walk")
        for t in anim.get_track_count():
            if anim.track_get_type(t) == Animation.TYPE_POSITION_3D \
                    and "Hips" in str(anim.track_get_path(t)):
                var mn := Vector3(1e9, 1e9, 1e9)
                var mx := Vector3(-1e9, -1e9, -1e9)
                for k in anim.track_get_key_count(t):
                    var v: Vector3 = anim.track_get_key_value(t, k)
                    mn = mn.min(v)
                    mx = mx.max(v)
                avanco = (mx - mn).length() * escala_esqueleto
    # mistura segue a velocidade; ciclo acelera ao correr
    _jogador.soltar_animacao()
    for i in 30:
        _jogador._atualizar_animacao(0.05, 0.0)
    var mistura_parado: float = _jogador._mistura
    for i in 30:
        _jogador._atualizar_animacao(0.05, _jogador.velocidade)
    var mistura_andando: float = _jogador._mistura
    var escala_andando: float = _jogador._escala_walk
    for i in 30:
        _jogador._atualizar_animacao(0.05,
            _jogador.velocidade_corrida)
    var mistura_correndo: float = _jogador._mistura
    var escala_correndo: float = _jogador._escala_correr
    for i in 30:
        _jogador._atualizar_animacao(0.05, 0.0)
    var mistura_ok: bool = mistura_parado < 0.05 \
        and mistura_andando > 0.95 and mistura_andando < 1.05 \
        and mistura_correndo > 1.95 and _jogador._mistura < 0.05
    var escala_ok: bool = absf(escala_andando
            - _jogador.velocidade / _jogador.VEL_NATURAL_WALK) < 0.05 \
        and absf(escala_correndo - _jogador.velocidade_corrida
            / _jogador.VEL_NATURAL_CORRER) < 0.05
    print("TESTE_ANIMACOES idle_s=", snappedf(dur_idle, 0.01),
        " walk_s=", snappedf(dur_walk, 0.01), " loops=", loops_ok,
        " avanco_quadril_m=", snappedf(avanco, 0.001),
        " mistura_parado=", snappedf(mistura_parado, 0.01),
        " mistura_andando=", snappedf(mistura_andando, 0.01),
        " mistura_correndo=", snappedf(mistura_correndo, 0.01),
        " escala_andando=", snappedf(escala_andando, 0.01),
        " escala_correndo=", snappedf(escala_correndo, 0.01), " ",
        "OK" if tem_idle and tem_walk and loops_ok and avanco < 0.08
            and mistura_ok and escala_ok else "FALHOU")

## Animacoes novas da mae (sentar, preparar_bebida, mudar_peso e
## 14 gestos do Gestures Pack): biblioteca completa, loop so nas
## tres de permanencia, gesto one-shot, raiz centrada (quadril
## horizontal perto da origem) e API tocar/parar funcionando.
func _testar_animacoes_novas() -> void:
    var lista: PackedStringArray = _jogador.lista_animacoes()
    var esperadas := ["correr", "sentar", "sentar_transicao",
        "preparar_bebida", "mudar_peso", "idle_visita",
        "idle_visita_masculino", "deitar", "deitar_transicao",
        "levantar_transicao",
        "reconhecer", "brava", "irritada", "confiante", "dispensar",
        "feliz", "concordar_forte", "concordar", "concordar_devagar",
        "desviar_olhar", "suspiro_alivio", "ironica", "negar",
        "pensativa", "pegar_objetos", "nao_filho", "conversa",
        "falar_telefone", "andar_cansada", "pensando", "bocejo",
        "queda_colapso", "abrir_coisas",
        "danca_belly", "danca_silly", "sentado_idle", "digitar"]
    var faltando: Array = []
    for nome in esperadas:
        if not lista.has(nome):
            faltando.append(nome)
    var modelo: Node3D = _jogador.get_node("Modelo")
    var tocador: AnimationPlayer = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            tocador = no
        pilha.append_array(no.get_children())
    var loops_ok := true
    var raiz_ok := true
    var escala_esqueleto := 1.0
    var pilha_esc: Array = [modelo]
    while not pilha_esc.is_empty():
        var no_esc: Node = pilha_esc.pop_back()
        if no_esc is Skeleton3D:
            escala_esqueleto = (no_esc as Skeleton3D) \
                .global_transform.basis.get_scale().y
        pilha_esc.append_array(no_esc.get_children())
    var mediana_idle := Vector2.ZERO
    if tocador and tocador.has_animation("idle"):
        var anim_idle := tocador.get_animation("idle")
        for t in anim_idle.get_track_count():
            if anim_idle.track_get_type(t) \
                    == Animation.TYPE_POSITION_3D \
                    and "Hips" in str(anim_idle.track_get_path(t)):
                var xs_i: Array = []
                var ys_i: Array = []
                for k in anim_idle.track_get_key_count(t):
                    var v_i: Vector3 = anim_idle \
                        .track_get_key_value(t, k)
                    xs_i.append(v_i.x)
                    ys_i.append(v_i.y)
                xs_i.sort()
                ys_i.sort()
                mediana_idle = Vector2(xs_i[xs_i.size() / 2],
                    ys_i[ys_i.size() / 2])
    for nome in esperadas:
        if not tocador or not tocador.has_animation(nome):
            loops_ok = false
            continue
        var anim := tocador.get_animation(nome)
        var quer_loop: bool = nome in ["correr", "sentar",
            "preparar_bebida", "mudar_peso", "idle_visita",
            "idle_visita_masculino", "deitar", "conversa",
            "falar_telefone", "andar_cansada",
            "danca_belly", "danca_silly", "sentado_idle",
            "digitar"]
        if quer_loop != (anim.loop_mode == Animation.LOOP_LINEAR):
            loops_ok = false
        if nome in ["sentar_transicao", "deitar", "deitar_transicao",
                "levantar_transicao"]:
            continue  # quadril vai p/ a cama de proposito
        for t in anim.get_track_count():
            if anim.track_get_type(t) == Animation.TYPE_POSITION_3D \
                    and "Hips" in str(anim.track_get_path(t)):
                var xs: Array = []
                var ys: Array = []
                for k in anim.track_get_key_count(t):
                    var v: Vector3 = anim.track_get_key_value(t, k)
                    xs.append(v.x)
                    ys.append(v.y)
                xs.sort()
                ys.sort()
                # horizontal no esqueleto da Godot = x/y (z e altura:
                # sentar desce de proposito); compara com o idle
                var mediana := Vector2(xs[xs.size() / 2],
                    ys[ys.size() / 2])
                if (mediana - mediana_idle).length() \
                        * escala_esqueleto > 0.12:
                    raiz_ok = false
    var api_ok: bool = _jogador.tocar_animacao(&"negar") \
        and _jogador.animacao_atual() == &"negar" \
        and not _jogador.tocar_animacao(&"nao_existe")
    _jogador.parar_animacao()
    print("TESTE_ANIMACOES_NOVAS total=", lista.size(),
        " faltando=", faltando, " loops=", loops_ok,
        " raiz_centrada=", raiz_ok, " api=", api_ok, " ",
        "OK" if faltando.is_empty() and loops_ok and raiz_ok
        and api_ok else "FALHOU")

## Deitar na cama (abertura do dia): biblioteca com deitar (loop
## de respiracao) + transicoes, E na cama deita (cobertor aparece,
## expressao cansada), fim da transicao entra no loop, levantar
## devolve a mae de pe ao lado leste com capsula e rosto neutro.
func _testar_deitar() -> void:
    var lista: PackedStringArray = _jogador.lista_animacoes()
    var biblioteca_ok: bool = lista.has("deitar") \
        and lista.has("deitar_transicao") \
        and lista.has("levantar_transicao") and _cobertor != null \
        and not _cobertor.visible
    _deitar()
    var deitou_ok: bool = _deitada_em == "cama_casal" \
        and _jogador.animacao_atual() == &"deitar_transicao" \
        and _cobertor.visible and _jogador.deitada \
        and (_jogador.get_node("Colisao") as CollisionShape3D) \
            .disabled
    # fim da transicao encadeia o loop deitada
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)
    var loop_ok: bool = _jogador.animacao_atual() == &"deitar"
    _levantar_da_cama()
    var levantando_ok: bool = _levantando \
        and _jogador.animacao_atual() == &"levantar_transicao"
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)
    var centro: Vector3 = (_pecas["cama_casal"]["no"] as Node3D) \
        .global_position
    var levantou_ok: bool = _deitada_em == "" and not _levantando \
        and not _jogador.deitada and not _cobertor.visible \
        and not (_jogador.get_node("Colisao") as CollisionShape3D) \
            .disabled \
        and _jogador.global_position.x > centro.x + 0.7 \
        and _jogador.expressao_atual() == &"neutra"
    # restaura o inicio (fora de casa, ajuda visivel) p/ a suite
    # de interacao que vem depois
    _jogador.ir_para(B(-2.7, 1.05, -0.05), B(0.1, 1.05, 1.05))
    _interagiu = false
    if _ajuda:
        _ajuda.visible = true
    print("TESTE_DEITAR biblioteca=", biblioteca_ok,
        " deitou=", deitou_ok, " loop=", loop_ok,
        " levantando=", levantando_ok, " levantou=", levantou_ok,
        " total=", lista.size(), " ",
        "OK" if biblioteca_ok and deitou_ok and loop_ok
        and levantando_ok and levantou_ok else "FALHOU")

## Reaproveitamento Mixamo entre personagens (retarget provado
## em 2026-12-26, folha em your_files/retarget-mixamo-prova.png):
## mae ganhou sentar_transicao do filho e os idles dos NPC novos
## (A-pose) retargetados; filho ganhou correr e gesto_feliz da
## mae. Sentar da mae encadeia transicao -> loop; gesto do filho
## toca pela API. Receita em ~/workspace/blender/lib/
## retarget_mixamo.py e no README ("Reaproveitar animacoes").
func _testar_retarget() -> void:
    var mae_lista: PackedStringArray = _jogador.lista_animacoes()
    var filho_lista: PackedStringArray = _filho.lista_animacoes()
    var bibliotecas_ok: bool = mae_lista.has("correr") \
        and mae_lista.has("sentar_transicao") \
        and mae_lista.has("idle_visita") \
        and mae_lista.has("idle_visita_masculino") \
        and filho_lista.has("sentar_transicao") \
        and filho_lista.has("correr") \
        and filho_lista.has("gesto_feliz")
    # cadeia do sentar: transicao primeiro, depois o loop
    var cadeia_ok: bool = _jogador.tocar_animacao(&"sentar") \
        and _jogador.animacao_atual() == &"sentar_transicao"
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)
    cadeia_ok = cadeia_ok \
        and _jogador.animacao_atual() == &"sentar"
    _jogador.parar_animacao()
    _jogador._process(0.3)
    var gesto_ok: bool = _filho.tocar_animacao(&"gesto_feliz") \
        and _filho.animacao_atual() == &"gesto_feliz" \
        and not _filho.tocar_animacao(&"correr")
    _filho.parar_animacao()
    print("TESTE_RETARGET bibliotecas=", bibliotecas_ok,
        " mae_total=", mae_lista.size(),
        " filho_total=", filho_lista.size(),
        " cadeia_sentar=", cadeia_ok, " gesto_filho=", gesto_ok,
        " ", "OK" if bibliotecas_ok and cadeia_ok and gesto_ok
        else "FALHOU")

## Acoes do polimento (2026-12-26): pegar objetos, "nao" na
## bagunca/birra do filho, conversa em mae/filho/NPCs, telefone,
## marcha cansada por exaustao, pensando na troca de roupa e
## bocejo antes de deitar. Cada gatilho com check proprio.
func _testar_acoes_polimento() -> void:
    _jogador.set_exaustao(0.0)
    _jogador.parar_animacao()
    # pegar: louca do armario (rotina), objeto da sala, movel
    var pegar_ok: bool = _rotina.pegar("prato_mae") \
        and _jogador.animacao_atual() == &"pegar_objetos"
    _rotina.devolver()
    _jogador.parar_animacao()
    pegar_ok = pegar_ok and _casa.pegar("livro_sala") \
        and _jogador.animacao_atual() == &"pegar_objetos"
    _casa.devolver()
    _jogador.parar_animacao()
    var cadeira_pos: Vector3 = (_pecas["cadeira_jantar_1"]["no"]
        as Node3D).global_position
    var cadeira_yaw: float = _pecas["cadeira_jantar_1"]["yaw"]
    _pegar("cadeira_jantar_1")
    pegar_ok = pegar_ok and _carregando == "cadeira_jantar_1" \
        and _jogador.animacao_atual() == &"pegar_objetos"
    _devolver("cadeira_jantar_1")
    _colocar_em("cadeira_jantar_1",
        Vector2(cadeira_pos.x, -cadeira_pos.z), cadeira_yaw)
    _jogador.parar_animacao()
    _jogador.fator_velocidade = 1.0
    # K21: filho bagunca -> mae faz "nao" SO na frente dele.
    # De costas (ele virado) nao dispara nem registra...
    _filho.ir_para_ponto(Vector2(3.55, 2.35), Vector2(4.30, 2.35))
    _jogador.ir_para(Vector3(2.30, 0.05, -2.35),
        Vector3(3.55, 0.9, -2.35))
    _jogador.parar_animacao()
    var repreensoes_antes: int = _filho.repreensoes()
    var nao_costas_ok: bool = _filho.fazer_bagunca("teste") \
        and _jogador.animacao_atual() != &"nao_filho" \
        and _filho.repreensoes() == repreensoes_antes
    _filho.parar_animacao()
    # ...de frente pra ele, dispara e ele reage (manhoso)
    _filho.ir_para_ponto(Vector2(3.55, 2.35), Vector2(2.30, 2.35))
    var nao_ok: bool = nao_costas_ok \
        and _filho.fazer_bagunca("teste") \
        and _jogador.animacao_atual() == &"nao_filho" \
        and _jogador.expressao_atual() == &"brava_contida" \
        and _filho.expressao_atual() == &"manhoso" \
        and _filho.repreensoes() == repreensoes_antes + 1
    _jogador.parar_animacao()
    _filho.parar_animacao()
    _filho._reacao_t = 0.0
    _filho._definir_expressao(&"neutra", true)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))  # canto dele p/ os checks seguintes
    # conversa em todos: mae, filho e NPCs (masc. e fem.)
    var conversa_ok: bool = Conversa.tocar(_jogador) \
        and Conversa.esta_conversando(_jogador) \
        and Conversa.parar(_jogador) \
        and Conversa.tocar(_filho) \
        and Conversa.esta_conversando(_filho) \
        and Conversa.parar(_filho)
    _filho.parar_animacao()
    # G7: os 12 corpos + biblioteca compartilhada do sexo
    for npc_nome in _visita.ELENCO.keys():
        var cena: PackedScene = load(
            "res://assets/npcs/" + npc_nome + ".glb")
        var npc: Node = cena.instantiate() if cena else null
        if npc == null:
            conversa_ok = false
            continue
        add_child(npc)
        var tocador_npc: AnimationPlayer = \
            _visita.preparar_npc(npc, npc_nome)
        var anims_ok: bool = tocador_npc != null \
            and tocador_npc.has_animation(&"idle_visita") \
            and tocador_npc.has_animation(&"walk") \
            and tocador_npc.has_animation(&"conversa") \
            and (not bool(_visita.ELENCO[npc_nome][1])
                or tocador_npc.has_animation(&"sentar"))
        # pose de verdade: trilha da biblioteca tem que resolver
        # no Skeleton3D do corpo (has_animation sozinho ja deixou
        # NPC congelado passar na Fase G)
        var esqueleto_npc: Skeleton3D = npc.get_node_or_null(
            "Rig_Mixamo_Lukas/Skeleton3D")
        var pose_ok := false
        if esqueleto_npc and tocador_npc.has_animation(&"walk"):
            tocador_npc.play(&"walk")
            tocador_npc.seek(0.05, true)
            var pose_antes: Transform3D = esqueleto_npc \
                .get_bone_global_pose(2)
            tocador_npc.seek(0.55, true)
            var pose_depois: Transform3D = esqueleto_npc \
                .get_bone_global_pose(2)
            pose_ok = pose_antes.origin.distance_to(
                pose_depois.origin) > 0.001 \
                or pose_antes.basis.y.dot(
                    pose_depois.basis.y) < 0.999
            tocador_npc.stop()
        conversa_ok = conversa_ok and anims_ok and pose_ok \
            and Conversa.tocar(npc) \
            and Conversa.esta_conversando(npc) \
            and Conversa.parar(npc) \
            and not Conversa.esta_conversando(npc)
        remove_child(npc)
        npc.queue_free()
    # telefone: atende, para e volta; deitada nao atende (bocejo)
    var telefone_ok: bool = telefone_tocando(0.1) \
        and _telefone_ativo \
        and _jogador.animacao_atual() == &"falar_telefone"
    _jogador.parar_animacao()
    telefone_ok = telefone_ok and not _telefone_ativo
    # marcha cansada segue a exaustao (rosto + ciclo da base)
    _jogador.set_exaustao(0.5)
    var cansada_ok: bool = _jogador.esta_cansada() \
        and _jogador.expressao_atual() == &"cansada" \
        and _jogador._no_walk.animation == &"andar_cansada" \
        and _jogador._no_correr.animation == &"andar_cansada"
    _jogador.set_exaustao(0.0)
    cansada_ok = cansada_ok and not _jogador.esta_cansada() \
        and _jogador._no_walk.animation == &"walk" \
        and _jogador._no_correr.animation == &"correr"
    # pensando no guarda-roupa: troca so na confirmacao; mover
    # (cancelar) antes nao troca
    var roupa_antes: String = _jogador.roupa_atual()
    var pensando_ok: bool = _casa.alternar(
            "guarda_roupa_roupas", false) \
        and _casa.trocando_roupa() \
        and _jogador.animacao_atual() == &"pensando" \
        and _jogador.roupa_atual() == roupa_antes
    _casa._confirmar_troca_roupa("guarda_roupa_roupas")
    pensando_ok = pensando_ok \
        and _jogador.roupa_atual() != roupa_antes
    _jogador.parar_animacao()
    _casa._trocando_roupa = false  # fim da sequencia (timer)
    _casa._pensando_geracao += 1
    var roupa_nova: String = _jogador.roupa_atual()
    pensando_ok = pensando_ok and _casa.alternar(
            "guarda_roupa_roupas", false) \
        and _casa.trocando_roupa()
    _jogador.parar_animacao()  # cancelou pensando: nao troca
    pensando_ok = pensando_ok and not _casa.trocando_roupa() \
        and _jogador.roupa_atual() == roupa_nova
    # bocejo antes de deitar; fim natural deita, levantar zera
    _ir_dormir()
    var bocejo_ok: bool = _bocejando_para_cama \
        and _jogador.animacao_atual() == &"bocejo" \
        and _jogador.nivel_exaustao >= 0.55 \
        and not telefone_tocando(0.1)
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)  # fim natural -> _deitar
    bocejo_ok = bocejo_ok and not _bocejando_para_cama \
        and _deitada_em == "cama_casal" \
        and not telefone_tocando(0.1)
    _levantar_da_cama()
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)
    bocejo_ok = bocejo_ok and _deitada_em == "" \
        and _jogador.nivel_exaustao == 0.0
    _jogador.ir_para(B(-2.7, 1.05, -0.05), B(0.1, 1.05, 1.05))
    _interagiu = false
    if _ajuda:
        _ajuda.visible = true
    print("TESTE_ACAO_PEGAR objetos_utensilio_movel=", pegar_ok,
        " ", "OK" if pegar_ok else "FALHOU")
    print("TESTE_ACAO_NAO bagunca_filho=", nao_ok, " ",
        "OK" if nao_ok else "FALHOU")
    print("TESTE_ACAO_CONVERSA mae_filho_npcs=", conversa_ok, " ",
        "OK" if conversa_ok else "FALHOU")
    print("TESTE_ACAO_TELEFONE atende_e_volta=", telefone_ok, " ",
        "OK" if telefone_ok else "FALHOU")
    print("TESTE_ACAO_CANSADA exaustao_marcha=", cansada_ok, " ",
        "OK" if cansada_ok else "FALHOU")
    print("TESTE_ACAO_PENSANDO troca_roupa=", pensando_ok, " ",
        "OK" if pensando_ok else "FALHOU")
    print("TESTE_ACAO_BOCEJO antes_de_deitar=", bocejo_ok, " ",
        "OK" if bocejo_ok else "FALHOU")

## Filho NPC presente: rig Mixamo do modelo anime novo (33
## ossos, 1,20 m), casa dele na sala, colisao propria e trechos entre
## waypoints livres dos moveis colocados (amostragem a cada 2 cm
## com a pegada dele). So a mae e jogavel (filho sem camera).
func _testar_filho_presenca() -> void:
    var modelo: Node3D = _filho.get_node("Modelo")
    var esqueleto: Skeleton3D = null
    var tocador: AnimationPlayer = null
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Skeleton3D:
            esqueleto = no
        if no is AnimationPlayer:
            tocador = no
        pilha.append_array(no.get_children())
    var ossos := esqueleto.get_bone_count() if esqueleto else 0
    var anims_ok: bool = tocador != null \
        and tocador.has_animation("idle") \
        and tocador.has_animation("walk") \
        and tocador.get_animation("idle").loop_mode \
            == Animation.LOOP_LINEAR \
        and tocador.get_animation("walk").loop_mode \
            == Animation.LOOP_LINEAR \
        and _filho.lista_animacoes().size() == 14
    var casa: Vector3 = _filho._ponto3d(_filho.CASA)
    var em_casa: bool = _filho.global_position.distance_to(casa) < 0.3
    var sem_camera: bool = _filho.get_node_or_null("PivoCamera") == null
    # trechos livres: amostra cada ligacao contra os moveis colocados
    var trechos_ok := true
    for de in _filho.LIGACOES:
        for para in _filho.LIGACOES[de]:
            if para < de:
                continue
            var a: Vector2 = _filho.PONTOS[de]
            var b: Vector2 = _filho.PONTOS[para]
            var passos := int(a.distance_to(b) / 0.02) + 1
            for i in passos + 1:
                var ponto: Vector2 = a.lerp(b, float(i) / passos)
                for id in _pecas:
                    if not _pecas[id]["colocada"] \
                            or float(_pecas[id]["base_atual"]) > 0.5:
                        continue
                    var no_peca: Node3D = _pecas[id]["no"]
                    if _ponto_em_poligono(
                            Vector2(ponto.x, -ponto.y),
                            _cantos_peca(id, no_peca.global_position,
                            _pecas[id]["yaw"]), 0.17):
                        if trechos_ok:
                            print("TRECHO_BLOQUEADO ", de, "->",
                                para, " em ", ponto, " movel ", id)
                        trechos_ok = false
    print("TESTE_FILHO_PRESENCA ossos=", ossos, " anims=", anims_ok,
        " em_casa=", em_casa, " pos=", _filho.global_position,
        " trechos_livres=", trechos_ok, " sem_camera=", sem_camera,
        " ", "OK" if ossos >= 33 and anims_ok and em_casa
        and trechos_ok and sem_camera else "FALHOU")

## Biblioteca de animacoes do filho anime: 7 animacoes, loops
## certos (pular one-shot), raiz horizontal centrada no idle
## (andar preguicoso nao viaja), API tocar/parar e integracao
## nas rotinas declarada na fila (preguicoso/sonolento na volta
## da cozinha, sentar em assento alto nas pausas -- nunca no chao).
func _testar_animacoes_filho() -> void:
    var lista: PackedStringArray = _filho.lista_animacoes()
    var esperadas := ["idle", "walk", "andar_preguicoso", "pular",
        "bravo", "sentar_chao", "sentar_cadeira",
        "sentar_transicao", "correr", "gesto_feliz",
        "deitar", "deitar_transicao", "levantar_transicao",
        "conversa"]
    var faltando: Array = []
    for nome in esperadas:
        if not lista.has(nome):
            faltando.append(nome)
    var modelo: Node3D = _filho.get_node("Modelo")
    var tocador: AnimationPlayer = null
    var escala_esqueleto := 1.0
    var pilha: Array = [modelo]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            tocador = no
        if no is Skeleton3D:
            escala_esqueleto = (no as Skeleton3D) \
                .global_transform.basis.get_scale().y
        pilha.append_array(no.get_children())
    var loops_ok := true
    var raiz_ok := true
    var mediana_idle := Vector2.ZERO
    if tocador and tocador.has_animation("idle"):
        var anim_idle := tocador.get_animation("idle")
        for t in anim_idle.get_track_count():
            if anim_idle.track_get_type(t) \
                    == Animation.TYPE_POSITION_3D \
                    and "Hips" in str(anim_idle.track_get_path(t)):
                var xs_i: Array = []
                var ys_i: Array = []
                for k in anim_idle.track_get_key_count(t):
                    var v_i: Vector3 = anim_idle \
                        .track_get_key_value(t, k)
                    xs_i.append(v_i.x)
                    ys_i.append(v_i.y)
                xs_i.sort()
                ys_i.sort()
                mediana_idle = Vector2(xs_i[xs_i.size() / 2],
                    ys_i[ys_i.size() / 2])
    for nome in esperadas:
        if not tocador or not tocador.has_animation(nome):
            loops_ok = false
            continue
        var anim := tocador.get_animation(nome)
        var quer_loop: bool = nome not in ["pular",
            "sentar_transicao", "gesto_feliz",
            "deitar_transicao", "levantar_transicao"]
        if quer_loop != (anim.loop_mode == Animation.LOOP_LINEAR):
            loops_ok = false
        if nome in ["sentar_transicao", "deitar", "deitar_transicao",
                "levantar_transicao"]:
            continue  # quadril vai p/ a cama de proposito
        for t in anim.get_track_count():
            if anim.track_get_type(t) == Animation.TYPE_POSITION_3D \
                    and "Hips" in str(anim.track_get_path(t)):
                var xs: Array = []
                var ys: Array = []
                for k in anim.track_get_key_count(t):
                    var v: Vector3 = anim.track_get_key_value(t, k)
                    xs.append(v.x)
                    ys.append(v.y)
                xs.sort()
                ys.sort()
                var mediana := Vector2(xs[xs.size() / 2],
                    ys[ys.size() / 2])
                if (mediana - mediana_idle).length() \
                        * escala_esqueleto > 0.12:
                    raiz_ok = false
                # andar preguicoso in-place: excursao horizontal
                # total pequena (antes viajava ~0,71 m no ciclo)
                if nome == "andar_preguicoso" and \
                        (float(xs[-1]) - float(xs[0])) \
                        * escala_esqueleto > 0.45:
                    raiz_ok = false
    var api_ok: bool = _filho.tocar_animacao(&"pular") \
        and _filho.animacao_atual() == &"pular" \
        and not _filho.tocar_animacao(&"nao_existe") \
        and not _filho.tocar_animacao(&"walk")
    _filho.parar_animacao()
    # integracao nas rotinas: fila da R2 tem volta preguicosa
    # sonolenta e pausa sentada em assento; R1 tambem senta
    _filho.iniciar_ronda(2)
    var fila_r2: Array = _filho._fila.duplicate()
    _filho.iniciar_ronda(1)
    var fila_r1: Array = _filho._fila.duplicate()
    var rotinas_ok := false
    var senta_ok := false
    for acao in fila_r2:
        if acao.get("andar", &"") == &"andar_preguicoso" \
                and acao.get("expressao", &"") == &"sonolento":
            rotinas_ok = true
    for acao in fila_r1 + fila_r2:
        if acao.get("tipo", "") == "sentar":
            senta_ok = true
        if acao.get("acao_espera", &"") == &"sentar_chao":
            senta_ok = false  # chao com essa animacao: nunca
    print("TESTE_ANIMACOES_FILHO total=", lista.size(),
        " faltando=", faltando, " loops=", loops_ok,
        " raiz_centrada=", raiz_ok, " api=", api_ok,
        " volta_preguicosa=", rotinas_ok, " senta_em_assento=",
        senta_ok, " ",
        "OK" if faltando.is_empty() and loops_ok and raiz_ok
        and api_ok and rotinas_ok and senta_ok else "FALHOU")

## Bracos procedurais (item 2): segurar uma/duas maos parado
## e andando (pernas do walk + bracos na frente), alcancar
## alto ao pegar/devolver louca do armario alto (corpo
## eleva junto -- ponta do pe/coluna/clavicula: pulso acima
## de 1,54 m e dedos acima do topo da cabeca, braco
## estendido, nao aceno na testa; corpo volta ao normal
## quando o envelope acaba),
## colo com maos embaixo dele (y>1,0), entrada gradual
## do peso, contexto copo = uma mao; filho pedir_colo (maos
## acima da cabeca), segurar andando, alcancar e colo.
func _testar_pose_bracos() -> void:
    _jogador.parar_animacao()
    _jogador.soltar_animacao()
    var pose_mae = _jogador._pose_bracos
    var duas_ok: bool = _jogador.definir_pose_bracos(
        &"segurar_duas_maos")
    for i in 14:
        _jogador._arvore.advance(0.016)
        pose_mae.aplicar(0.016)
    var est: Dictionary = _jogador.pose_bracos_estado()
    duas_ok = duas_ok and float(est["peso"]) > 0.9 \
        and (est["mao_direita"] as Vector3).y > 0.84 \
        and (est["mao_direita"] as Vector3).z > 0.19 \
        and (est["mao_esquerda"] as Vector3).y > 0.84 \
        and (est["mao_esquerda"] as Vector3).z > 0.19
    var pe_base: float = maxf(
        (est["pe_direito"] as Vector3).y,
        (est["pe_esquerdo"] as Vector3).y)
    # andando: ciclo walk nas pernas, bracos segurando
    _jogador.congelar_pose_bracos(&"segurar_duas_maos")
    _jogador.congelar_animacao(1.0, 0.45)
    pose_mae.aplicar(0.016)
    est = _jogador.pose_bracos_estado()
    var andando_ok: bool = \
        (est["mao_direita"] as Vector3).z > 0.19 \
        and (est["mao_esquerda"] as Vector3).z > 0.19
    _jogador.soltar_animacao()
    _jogador.definir_pose_bracos(&"")
    # contexto real: copo do armario alto = alcancar + uma mao
    var pegou: bool = _rotina.pegar("copo_mae")
    _jogador._process(0.3)  # mistura do gesto sai, acao limpa
    var alcancar_ok: bool = pegou \
        and _jogador.animacao_atual() == &"" \
        and _jogador.pose_bracos_estado()["pose"] \
            == &"alcancar_alto"
    for i in 11:
        _jogador._arvore.advance(0.05)
        pose_mae.aplicar(0.05)
    est = _jogador.pose_bracos_estado()
    var mao_alcancar: Vector3 = est["mao_direita"]
    var dedo_alcancar: Vector3 = est["dedo_direito"]
    var cabeca_alcancar: Vector3 = est["cabeca_topo"]
    alcancar_ok = alcancar_ok \
        and mao_alcancar.y > cabeca_alcancar.y \
        and mao_alcancar.z < 0.20 \
        and dedo_alcancar.y > cabeca_alcancar.y + 0.04 \
        and float(est["corpo"]) > 0.9
    for i in 24:  # envelope acaba, sobra segurar o copo
        _jogador._arvore.advance(0.05)
        pose_mae.aplicar(0.05)
    _jogador._atualizar_pose_bracos()
    var contexto_ok: bool = \
        _jogador.pose_bracos_estado()["pose"] \
            == &"segurar_uma_mao"
    var devolveu: bool = _rotina.devolver()
    alcancar_ok = alcancar_ok and devolveu \
        and _jogador.pose_bracos_estado()["pose"] \
            == &"alcancar_alto"
    # entrada sem pulo: peso sobe gradual, nao salta p/ 1
    for i in 30:
        _jogador._arvore.advance(0.05)
        pose_mae.aplicar(0.05)
    _jogador.definir_pose_bracos(&"segurar_uma_mao")
    pose_mae.aplicar(0.016)
    pose_mae.aplicar(0.016)
    var gradual_ok: bool = pose_mae.peso_atual() > 0.02 \
        and pose_mae.peso_atual() < 0.6
    # elevacao do corpo desceu junto com o envelope
    var corpo_ok: bool = \
        float(_jogador.pose_bracos_estado()["corpo"]) < 0.02
    _jogador.definir_pose_bracos(&"")
    # depois2 pe sem flutuar, medido congelado como a foto
    # (no contexto a arvore anda e o tornozelo sobe pela
    # animacao, nao pela ponta do pe): tornozelo sobe no
    # maximo ~3,5 cm sobre a base; era +5,5 cm de quadril
    # e lia levitacao na bota sem dedo. Mao segue acima da
    # cabeca com a ponta do pe contida.
    _jogador.congelar_pose_bracos(&"alcancar_alto")
    _jogador.congelar_animacao(0.0, 0.0)
    pose_mae.aplicar(0.016)
    est = _jogador.pose_bracos_estado()
    var mao_congelada: Vector3 = est["mao_direita"]
    var cabeca_congelada: Vector3 = est["cabeca_topo"]
    var pe_alcancar: float = maxf(
        (est["pe_direito"] as Vector3).y,
        (est["pe_esquerdo"] as Vector3).y)
    alcancar_ok = alcancar_ok \
        and pe_alcancar < pe_base + 0.035 \
        and (est["mao_direita"] as Vector3).y \
            > (est["cabeca_topo"] as Vector3).y
    _jogador.soltar_animacao()
    _jogador.definir_pose_bracos(&"")
    # colo depois2: maos EMBAIXO do bumbum/coxas dele --
    # quadril dele a COLO_ALTURA+0,55 ~1,03 e centro a
    # COLO_DISTANCIA; mao logo abaixo do quadril e z alem
    # do centro dele (antes z 0,30 com ele a 0,42 = maos
    # atras dele, na altura das costas)
    _jogador.congelar_pose_bracos(&"segurar_colo")
    _jogador.congelar_animacao(0.0, 0.0)
    pose_mae.aplicar(0.016)
    est = _jogador.pose_bracos_estado()
    var mao_colo_mae: Vector3 = est["mao_direita"]
    var colo_mae_ok: bool = \
        (est["mao_direita"] as Vector3).y > 0.86 \
        and (est["mao_direita"] as Vector3).y < 1.0 \
        and (est["mao_esquerda"] as Vector3).y > 0.86 \
        and (est["mao_esquerda"] as Vector3).y < 1.0 \
        and (est["mao_direita"] as Vector3).z \
            >= pose_mae.COLO_DISTANCIA \
        and (est["mao_esquerda"] as Vector3).z \
            >= pose_mae.COLO_DISTANCIA \
        and float(est["colo"]) > 0.9
    _jogador.soltar_animacao()
    _jogador.definir_pose_bracos(&"")
    # filho: pedir colo, segurar andando, alcancar, colo
    _filho.parar_animacao()
    _filho.soltar_animacao()
    var pose_filho = _filho._pose_bracos
    _filho.congelar_pose_bracos(&"pedir_colo")
    _filho.congelar_animacao(0.0, 0.0)
    pose_filho.aplicar(0.016)
    var est_f: Dictionary = _filho.pose_bracos_estado()
    var pedir_ok: bool = \
        (est_f["mao_direita"] as Vector3).y > 0.93 \
        and (est_f["mao_esquerda"] as Vector3).y > 0.93
    _filho.congelar_pose_bracos(&"segurar_duas_maos")
    _filho.congelar_animacao(1.0, 0.4)
    pose_filho.aplicar(0.016)
    est_f = _filho.pose_bracos_estado()
    var filho_segurar_ok: bool = \
        (est_f["mao_direita"] as Vector3).z > 0.14 \
        and (est_f["mao_esquerda"] as Vector3).z > 0.14 \
        and (est_f["mao_direita"] as Vector3).y > 0.68 \
        and (est_f["mao_esquerda"] as Vector3).y > 0.68
    _filho.congelar_pose_bracos(&"alcancar_alto")
    _filho.congelar_animacao(0.0, 0.0)
    pose_filho.aplicar(0.016)
    est_f = _filho.pose_bracos_estado()
    var filho_alcancar_ok: bool = \
        (est_f["mao_direita"] as Vector3).y > 1.14 \
        and (est_f["mao_direita"] as Vector3).z < 0.14 \
        and (est_f["dedo_direito"] as Vector3).y \
            > (est_f["cabeca_topo"] as Vector3).y + 0.015 \
        and (est_f["pe_direito"] as Vector3).y < 0.09 \
        and float(est_f["corpo"]) > 0.9
    _filho.congelar_pose_bracos(&"colo")
    pose_filho.aplicar(0.016)
    est_f = _filho.pose_bracos_estado()
    # depois2: maos segurando nela (z local ~0,15 = peito
    # dela a COLO_DISTANCIA) e pernas dobradas abracando:
    # joelho a frente do quadril, abaixo dele e aberto p/
    # fora; pe abaixo do joelho (canela descendo ao lado
    # dela), nao perna reta pendurada
    var joelho_d: Vector3 = est_f["joelho_direito"]
    var joelho_e: Vector3 = est_f["joelho_esquerdo"]
    var quadril_f: Vector3 = est_f["quadril"]
    var colo_ok: bool = \
        (est_f["mao_direita"] as Vector3).z > 0.10 \
        and (est_f["mao_esquerda"] as Vector3).z > 0.10 \
        and joelho_d.z > quadril_f.z + 0.08 \
        and joelho_e.z > quadril_f.z + 0.08 \
        and joelho_d.y < quadril_f.y - 0.015 \
        and joelho_e.y < quadril_f.y - 0.015 \
        and absf(joelho_d.x) > 0.10 \
        and absf(joelho_e.x) > 0.10 \
        and (est_f["pe_direito"] as Vector3).y \
            < joelho_d.y - 0.06 \
        and (est_f["pe_esquerdo"] as Vector3).y \
            < joelho_e.y - 0.06 \
        and float(est_f["colo"]) > 0.9
    _filho.soltar_animacao()
    _filho.definir_pose_bracos(&"")
    _filho.iniciar_ronda(1)
    print("TESTE_POSE_BRACOS duas_maos=", duas_ok,
        " andando=", andando_ok, " alcancar_alto=", alcancar_ok,
        " mao_alcancar=", mao_alcancar,
        " contexto_copo=", contexto_ok, " gradual=", gradual_ok,
        " filho_pedir_colo=", pedir_ok,
        " filho_segurar=", filho_segurar_ok,
        " filho_alcancar=", filho_alcancar_ok, " colo=", colo_ok,
        " colo_mae=", colo_mae_ok, " corpo_volta=", corpo_ok,
        " dedo_alcancar=", dedo_alcancar,
        " cabeca_topo=", cabeca_alcancar,
        " joelho_colo=", joelho_d, " quadril_filho=",
        quadril_f, " mao_colo_mae=", mao_colo_mae,
        " pe_base=", pe_base, " pe_alcancar=", pe_alcancar,
        " mao_colo_filho=", est_f["mao_direita"],
        " pe_colo_filho=", est_f["pe_direito"],
        " mao_congelada=", mao_congelada,
        " cabeca_congelada=", cabeca_congelada,
        " joelho_e=", joelho_e,
        " pe_e=", est_f["pe_esquerdo"],
        " mao_e=", est_f["mao_esquerda"],
        " ", "OK" if duas_ok and andando_ok and alcancar_ok
            and contexto_ok and gradual_ok and corpo_ok
            and pedir_ok
            and filho_segurar_ok and filho_alcancar_ok
            and colo_ok and colo_mae_ok else "FALHOU")


## Varredura de colisoes/assentos (pedido do Lukas): caixa de
## colisao dos sentaveis acompanha o visual (sofa/poltrona nao
## atravessam mais), assento livre p/ o filho existe com altura
## real, mae senta/levanta restaurando posicao e capsula, e
## ninguem pega/devolve o movel com gente sentada.
func _testar_assentos_colisoes() -> void:
    var colisoes_ok := true
    for id in ["sofa", "poltrona", "cadeira_jantar_1",
            "banqueta_1", "cadeira_escritorio", "cama_casal"]:
        var p: Dictionary = _pecas[id]
        var col: Array = p["col"]
        var tam: Array = p["tamanho"]
        if float(col[0]) < float(tam[0]) - 0.12 \
                or float(col[1]) < float(tam[1]) - 0.12:
            colisoes_ok = false
    var opcoes := assentos_para_filho()
    var assento_ok: bool = not opcoes.is_empty() \
        and String(opcoes[0]["id"]) == "sofa" \
        and absf(float(opcoes[0]["altura_assento"]) - 0.505) < 0.01
    var pos_antes := _jogador.global_position
    _sentar("sofa")
    var mae_sentou: bool = _sentado_em == "sofa" \
        and (_jogador.get_node("Colisao") as CollisionShape3D).disabled
    _pegar("sofa")
    var nao_pegou: bool = _carregando != "sofa"
    _levantar(true)
    var mae_levantou: bool = _sentado_em == "" \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled \
        and _jogador.global_position.distance_to(pos_antes) < 0.05
    # o teste sentou/levantou: devolve a ajuda inicial p/ a suite
    _interagiu = false
    if _ajuda:
        _ajuda.visible = true
    print("TESTE_ASSENTOS colisoes_fieis=", colisoes_ok,
        " assento_filho=", assento_ok,
        " mae_senta_levanta=", mae_sentou and mae_levantou,
        " nao_pega_ocupado=", nao_pegou, " ",
        "OK" if colisoes_ok and assento_ok and mae_sentou
        and mae_levantou and nao_pegou else "FALHOU")

## Filho sentando em assento alto (suite de interacao): sobe no
## sofa com a transicao, fica com a origem elevada (pernas
## danglando, nunca no chao), desce e volta pra ronda; sem
## assento (casa vazia) espera em pe, sem sentar_chao.
func _testar_filho_sentado() -> void:
    _montar_layout_video()
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _filho.definir_ativo(true)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.iniciar_ronda(1)
    _filho._fila = [{"tipo": "sentar", "tempo": 3.0,
        "expressao": &"feliz"}]
    _filho._acao_iniciada = false
    Engine.time_scale = 3.0
    var sentou := false
    var altura_origem := 0.0
    var anim_sentado := &""
    for i in 1800:
        await get_tree().physics_frame
        if _filho.sentado_em == "sofa" \
                and _filho.estado == "sentado":
            sentou = true
            altura_origem = _filho.global_position.y
            anim_sentado = _filho.animacao_atual()
            if anim_sentado == &"sentar_cadeira":
                break
    var desceu := false
    for i in 1800:
        await get_tree().physics_frame
        if sentou and _filho.sentado_em == "" \
                and _filho.global_position.y < 0.05:
            desceu = true
            break
    # sem assento: casa vazia, espera em pe e nao usa sentar_chao
    _esvaziar_casa()
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.iniciar_ronda(1)
    _filho._fila = [{"tipo": "sentar", "tempo": 2.0,
        "expressao": &"feliz"}]
    _filho._acao_iniciada = false
    var nunca_chao := true
    var esperou_pe := false
    for i in 900:
        await get_tree().physics_frame
        if _filho.animacao_atual() == &"sentar_chao" \
                or _filho.sentado_em != "":
            nunca_chao = false
        if _filho._sentar_fase == "espera_pe":
            esperou_pe = true
        if esperou_pe and _filho._sentar_fase == "":
            break
    Engine.time_scale = 1.0
    var capsula_ok: bool = not (_filho.get_node("Colisao")
        as CollisionShape3D).disabled
    print("TESTE_FILHO_SENTADO sentou_sofa=", sentou,
        " altura_origem=", snappedf(altura_origem, 0.01),
        " anim=", anim_sentado, " desceu=", desceu,
        " sem_assento_espera_pe=", esperou_pe and nunca_chao,
        " capsula=", capsula_ok, " ",
        "OK" if sentou and altura_origem > 0.2
        and anim_sentado == &"sentar_cadeira" and desceu
        and esperou_pe and nunca_chao and capsula_ok else "FALHOU")
    _montar_layout_video()
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.definir_ativo(false)

## Comportamento do filho (suite de interacao): passeia entre
## waypoints sem sair da sala/cozinha, olha pra mae quando ela
## chega perto, segue mantendo distancia e volta pra casa dele
## quando ela sai. Relogio acelerado p/ o teste nao demorar.
func _testar_filho_comportamento() -> void:
    _montar_layout_video()
    _filho.definir_ativo(true)
    _filho._espera_seguir = 0.0
    Engine.time_scale = 3.0
    # mae longe (calçada): filho passeia ate o oeste da sala
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.forcar_passeio(2)
    var chegou := false
    var dentro := true
    for i in 900:
        await get_tree().physics_frame
        var pos := _filho.global_position
        if pos.x < 0.1 or pos.x > 4.42 or -pos.z < 0.1 or -pos.z > 5.9:
            dentro = false
        if Vector2(pos.x, -pos.z).distance_to(
                Vector2(1.05, 3.05)) < 0.25:
            chegou = true
            break
    var passeio_ok: bool = chegou and dentro
    # mae chega perto: ele olha pra ela e depois segue
    _filho._parar(30.0)
    _filho._espera_seguir = 0.0
    _jogador.ir_para(B(2.30, 2.85, 0.15), B(1.05, 3.05, 0.7))
    var olhou := false
    for i in 300:
        await get_tree().physics_frame
        if _filho.estado in ["olhando_mae", "seguindo"]:
            var d := _jogador.global_position - _filho.global_position
            var yaw_mae := atan2(-d.x, -d.z)
            if absf(wrapf(_filho.rotation.y - yaw_mae, -PI, PI)) < 0.4:
                olhou = true
                break
    # mae anda p/ leste da sala: ele segue e mantem distancia
    _jogador.ir_para(B(3.20, 2.90, 0.15), B(4.2, 2.90, 1.0))
    var seguiu := false
    var dist_min := 99.0
    for i in 900:
        await get_tree().physics_frame
        var dist := _filho.global_position.distance_to(
            _jogador.global_position)
        dist_min = minf(dist_min, dist)
        if _filho.estado == "seguindo" and dist < 1.15:
            seguiu = true
            break
    # mae sai de casa: ele volta pro ponto dele
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    var voltou := false
    for i in 1200:
        await get_tree().physics_frame
        if _filho.global_position.distance_to(
                _filho._ponto3d(_filho.CASA)) < 0.35:
            voltou = true
            break
    # vigia anti-sumico: fora da sala/cozinha ou travado repetido
    # atras de movel, ele teleporta de volta pro canto dele
    _filho.global_position = B(6.5, 1.5, 0.02)  # banheiro
    _filho._vigiar_sumico(1.1, Vector3.ZERO)
    var recuperou_fora: bool = _filho.global_position.distance_to(
        _filho._ponto3d(_filho.CASA)) < 0.05
    _filho.ir_para_ponto(Vector2(1.05, 3.05), Vector2(2.30, 2.85))
    _filho.estado = "andando"
    _filho._ancora_progresso = _filho.global_position
    _filho._sem_progresso = 4.9
    _filho._travamentos = 1
    _filho._vigiar_sumico(0.2, Vector3(0.5, 0.0, 0.0))
    var recuperou_travado: bool = _filho.global_position.distance_to(
        _filho._ponto3d(_filho.CASA)) < 0.05
    print("TESTE_FILHO_RECUPERACAO fora_da_area=", recuperou_fora,
        " travado_repetido=", recuperou_travado, " ",
        "OK" if recuperou_fora and recuperou_travado else "FALHOU")
    Engine.time_scale = 1.0
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    print("TESTE_FILHO_NPC passeio=", passeio_ok, " olhou_mae=", olhou,
        " seguiu=", seguiu, " dist_min=", snappedf(dist_min, 0.01),
        " voltou_casa=", voltou, " estado=", _filho.estado, " ",
        "OK" if passeio_ok and olhou and seguiu and voltou
        and dist_min > 0.35 else "FALHOU")

## Rotinas em ronda do filho e do gato (pedido 2026-12-26):
## simula o ciclo completo dos dois com relogio acelerado e
## confere: os dois passam pelas 4 rotinas e voltam pra R1,
## filho vai ao corredor e olha o gato, gato sobe na bancada
## (altura > 0,9), ninguem sai da casa nem teleporta/pisca
## (salto de posicao por frame pequeno), e a escala do ciclo
## walk do filho acompanha a velocidade real do corpo.
func _testar_rotinas() -> void:
    _montar_layout_video()
    _jogador.ir_para(B(2.30, 2.85, 0.15), B(3.4, 2.8, 0.7))
    _filho.definir_ativo(true)
    _gato.definir_ativo(true)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.iniciar_ronda(1)
    _gato.posicionar(Vector2(2.25, 3.05), 0.0, Vector2(3.4, 2.8))
    _gato.iniciar_ronda(1)
    Engine.time_scale = 5.0
    var rotinas_filho := {}
    var rotinas_gato := {}
    var filho_no_corredor := false
    var filho_olhou_gato := false
    var gato_altura_max := 0.0
    var dentro := true
    var salto_max := 0.0
    var escala_ok := true
    var pos_gato_ant := _gato.global_position
    var frames := 0
    # ciclo completo dos dois leva ~80 s simulados; teto folgado
    while frames < 3600:
        await get_tree().physics_frame
        frames += 1
        rotinas_filho[_filho.rotina] = true
        rotinas_gato[_gato.rotina] = true
        var pf := _filho.global_position
        var pg := _gato.global_position
        if pf.x > 4.6:
            filho_no_corredor = true
        if _filho.estado == "olhando_gato":
            filho_olhou_gato = true
        gato_altura_max = maxf(gato_altura_max, pg.y)
        if pf.x < 0.05 or pf.x > 5.45 or -pf.z < 0.05 \
                or -pf.z > 5.95 or pg.x < 0.05 or pg.x > 9.95 \
                or -pg.z < 0.05 or -pg.z > 5.95 or pg.y < -0.1:
            dentro = false
        salto_max = maxf(salto_max,
            pg.distance_to(pos_gato_ant))
        pos_gato_ant = pg
        var vel_filho := Vector2(_filho.velocity.x,
            _filho.velocity.z).length()
        if vel_filho > 0.3 and absf(_filho._escala_walk
                - vel_filho / _filho.VEL_NATURAL_WALK) > 0.45:
            escala_ok = false
        if rotinas_filho.size() == 4 and rotinas_gato.size() == 4 \
                and _filho.rotina == 1 and _gato.rotina == 1 \
                and frames > 600:
            break
    Engine.time_scale = 1.0
    var ok: bool = rotinas_filho.size() == 4 \
        and rotinas_gato.size() == 4 and filho_no_corredor \
        and filho_olhou_gato and gato_altura_max > 0.9 \
        and dentro and salto_max < 0.30 and escala_ok
    print("TESTE_ROTINAS filho=", rotinas_filho.keys(),
        " gato=", rotinas_gato.keys(),
        " filho_corredor=", filho_no_corredor,
        " olhou_gato=", filho_olhou_gato,
        " gato_altura_max=", snappedf(gato_altura_max, 0.01),
        " dentro=", dentro,
        " salto_max_gato=", snappedf(salto_max, 0.001),
        " escala_walk_ok=", escala_ok,
        " segundos_simulados=", snappedf(frames * 5.0 / 60.0, 0.1),
        " ", "OK" if ok else "FALHOU")
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _gato.posicionar(Vector2(2.25, 3.05), 0.0, Vector2(3.4, 2.8))
    _gato.definir_ativo(false)

## Cada interruptor: altura 1,10-1,20 m e placa encostada numa parede
## (distancia do centro ao retangulo da parede <= 0,02 m na planta;
## interruptor no vao da porta ou flutuando reprova aqui).
func _testar_interruptores() -> void:
    for it in INTERRUPTORES:
        var p := Vector2(it[1], it[2])
        var menor := 1e9
        for c in CAIXAS:
            if float(c[4]) < 2.0:
                continue
            var dx := maxf(maxf(c[0] - p.x, p.x - c[2]), 0.0)
            var dy := maxf(maxf(c[1] - p.y, p.y - c[3]), 0.0)
            menor = minf(menor, Vector2(dx, dy).length())
        var ok: bool = float(it[3]) >= 1.10 and float(it[3]) <= 1.20 \
            and menor <= 0.02 and _luzes.has(it[0])
        print("TESTE_INTERRUPTOR ", it[0], " altura=", it[3],
            " dist_parede=", snappedf(menor, 0.001), " ",
            "OK" if ok else "FALHOU")

## Banheiro nas medidas de referencia: tampo da bancada 0,85-0,92 m,
## eixo do vaso a ~0,40 m da parede leste, box >= 0,80 m.
func _testar_banheiro() -> void:
    var tampo := 0.0
    for sup in SUPORTES:
        if sup[0] > 5.0:
            tampo = float(sup[4])
    var eixo_vaso := 0.0
    var box_largura := 0.0
    for c in CAIXAS:
        if c[0] > 6.7 and c[1] < 0.2:
            eixo_vaso = (float(c[0]) + float(c[2])) * 0.5
        if c[0] > 6.4 and c[1] > 2.1:
            box_largura = float(c[3]) - float(c[1])
    var ok: bool = tampo >= 0.85 and tampo <= 0.92 \
        and absf(7.42 - eixo_vaso - 0.40) < 0.03 and box_largura >= 0.80
    print("TESTE_BANHEIRO_ALINHADO tampo=", tampo, " eixo_vaso=",
        eixo_vaso, " dist_parede_leste=", snappedf(7.42 - eixo_vaso, 0.01),
        " box=", snappedf(box_largura, 0.01), " ",
        "OK" if ok else "FALHOU")

func _raio_passa(de: Vector2, para: Vector2) -> bool:
    var consulta := PhysicsRayQueryParameters3D.create(
        B(de.x, de.y, 1.2), B(para.x, para.y, 1.2))
    consulta.collision_mask = 5
    consulta.exclude = [_jogador.get_rid()]
    return get_world_3d().direct_space_state \
        .intersect_ray(consulta).is_empty()

## Folha fechada: base no piso, topo a 2,10 m, largura do vao e
## espessura fina (folha diagonal da exportacao antiga falharia aqui).
func _testar_geometria_portas() -> void:
    for id in _portas:
        var folha: Node3D = (_portas[id]["pivo"] as Node3D) \
            .get_node("Folha")
        var aabb := AABB()
        var primeiro := true
        var pilha: Array = [folha]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D:
                var caixa: AABB = (no as MeshInstance3D) \
                    .global_transform * (no as MeshInstance3D).get_aabb()
                aabb = caixa if primeiro else aabb.merge(caixa)
                primeiro = false
            pilha.append_array(no.get_children())
        var largura := _largura_folha(_portas[id]["dados"])
        var maior := maxf(aabb.size.x, aabb.size.z)
        var menor := minf(aabb.size.x, aabb.size.z)
        var ok: bool = aabb.position.y > -0.02 and aabb.position.y < 0.03 \
            and absf(aabb.end.y - 2.10) < 0.03 \
            and absf(maior - largura) < 0.06 and menor < 0.25  # folha + macanetas
        print("TESTE_PORTA_GEOMETRIA ", id, " base=",
            snappedf(aabb.position.y, 0.01), " topo=",
            snappedf(aabb.end.y, 0.01), " maior=",
            snappedf(maior, 0.01), " menor=", snappedf(menor, 0.01),
            " ", "OK" if ok else "FALHOU")

func _testar_passagens() -> void:
    await get_tree().physics_frame
    await get_tree().physics_frame
    var espaco := get_world_3d().direct_space_state
    var testes := [
        # porta de entrada fechada bloqueia; parede oeste tambem
        ["porta_entrada_fechada", Vector2(-0.8, 1.05), Vector2(0.8, 1.05), false],
        ["parede_oeste", Vector2(-0.8, 3.0), Vector2(0.8, 3.0), false],
        ["abertura_sala_corredor", Vector2(3.5, 3.0), Vector2(5.0, 3.0), true],
        ["porta_banheiro_fechada", Vector2(5.0, 1.6), Vector2(6.4, 1.6), false],
        ["porta_quarto_fechada", Vector2(5.0, 4.3), Vector2(6.4, 4.3), false],
        ["porta_quarto2_fechada", Vector2(8.4, 3.9), Vector2(8.4, 2.3), false],
        ["parede_externa_sul", Vector2(2.2, 0.8), Vector2(2.2, -0.8), false],
    ]
    for t in testes:
        var consulta := PhysicsRayQueryParameters3D.create(
            B(t[1].x, t[1].y, 1.2), B(t[2].x, t[2].y, 1.2))
        consulta.collision_mask = 5
        consulta.exclude = [_jogador.get_rid()]
        var passou := espaco.intersect_ray(consulta).is_empty()
        print("TESTE_COLISAO ", t[0], " passou=", passou, " esperado=", t[3],
            " ", "OK" if passou == bool(t[3]) else "FALHOU")

## BFS em grade (0,05 m) com o raio do jogador, da rua ate cada comodo
## (portas consideradas abertas). Com pecas colocadas, elas bloqueiam.
func _testar_rotas(rotulo: String) -> void:
    var passo := 0.05
    var raio := 0.22
    var obstaculos: Array = []
    for c in CAIXAS:
        obstaculos.append([c[0], c[1], c[2], c[3]])
    for f in FIXOS:
        obstaculos.append([f[1], f[2], f[3], f[4]])
    if not _papel_usado:
        obstaculos.append([PAPEL_POS.x - 0.24, PAPEL_POS.y - 0.24,
            PAPEL_POS.x + 0.24, PAPEL_POS.y + 0.24])
    for id in _pecas:
        if not _pecas[id]["colocada"]:
            continue
        if float(_pecas[id]["base_atual"]) > 0.5:
            continue  # assentada num tampo, nao bloqueia a passagem
        var p: Dictionary = _pecas[id]
        var no: Node3D = p["no"]
        var col: Array = p["col"]
        var offset: Vector2 = p["offset"]
        # pegada girada aproximada pela caixa envolvente dos cantos
        var cantos := _cantos_peca(id, no.global_position, p["yaw"])
        var xs := [cantos[0].x, cantos[1].x, cantos[2].x, cantos[3].x]
        var ys := [-cantos[0].y, -cantos[1].y, -cantos[2].y, -cantos[3].y]
        obstaculos.append([xs.min(), ys.min(), xs.max(), ys.max()])
    var x_min := -2.5
    var nx := int(12.5 / passo)
    var ny := int(6.0 / passo)
    var bloqueado := {}
    for ix in nx:
        for iy in ny:
            var x := x_min + (ix + 0.5) * passo
            var y := (iy + 0.5) * passo
            for o in obstaculos:
                var dx := maxf(maxf(o[0] - x, x - o[2]), 0.0)
                var dy := maxf(maxf(o[1] - y, y - o[3]), 0.0)
                if dx * dx + dy * dy < raio * raio:
                    bloqueado[Vector2i(ix, iy)] = true
                    break
    var inicio := Vector2i(int((-1.7 - x_min) / passo), int(1.05 / passo))
    var visitado := {inicio: true}
    var fila: Array = [inicio]
    while not fila.is_empty():
        var atual: Vector2i = fila.pop_front()
        for d in [Vector2i(1, 0), Vector2i(-1, 0),
                Vector2i(0, 1), Vector2i(0, -1)]:
            var viz: Vector2i = atual + d
            if viz.x < 0 or viz.y < 0 or viz.x >= nx or viz.y >= ny:
                continue
            if bloqueado.has(viz) or visitado.has(viz):
                continue
            visitado[viz] = true
            fila.append(viz)
    var destinos := {
        "sala": Vector2(2.3, 2.75), "cozinha": Vector2(1.0, 5.0),
        "corredor": Vector2(5.0, 3.0), "banheiro": Vector2(6.5, 1.55),
        "quarto_principal": Vector2(6.3, 4.3), "quarto_2": Vector2(8.4, 2.6),
    }
    for nome in destinos:
        var alvo: Vector2 = destinos[nome]
        var celula := Vector2i(int((alvo.x - x_min) / passo),
            int(alvo.y / passo))
        var ok := false
        for dx in range(-4, 5):
            for dy in range(-4, 5):
                if visitado.has(celula + Vector2i(dx, dy)):
                    ok = true
        print("TESTE_ROTA_", rotulo, " ", nome, " ",
            "OK" if ok else "FALHOU")

## Circulacao no quarto principal com colisao real: dirige a mae
## (Input + move_and_slide, 3a pessoa como no print do Lukas) do
## corredor ate a mesa de cabeceira leste, passando pela lateral
## oeste, pe da cama e frente do guarda-roupa. Regressao de
## 2026-12-26: o vao no pe da cama era 0,45 m p/ capsula de
## 0,44 m de diametro e ela nao passava; o BFS antigo so testava
## a entrada do quarto (lado oeste) e nunca pegou isso.
func _testar_circulacao_quarto() -> void:
    # Auditoria 2026-12-29 (0/9, camera fora da sala): a suite
    # abriu o inventario la atras e nunca saiu do modo -- a
    # camera livre K47 ficou ativa, a mae congelada
    # (congelado_modal) e o WASD voando a camera livre. Nao era
    # a circulacao: era estado vazado. Sai do modo antes.
    if _modo_inventario or _cam_livre:
        _desativar_modo_inventario()
    _montar_layout_video()
    if not _portas["quarto_principal"]["aberta"]:
        _alternar_porta("quarto_principal")
        await get_tree().create_timer(0.85).timeout
    _filho.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _jogador.definir_visao(true, true)
    _jogador.ir_para(B(5.0, 4.3, 0.15), B(6.5, 4.3, 1.0))
    await get_tree().physics_frame
    await get_tree().physics_frame
    var rota := [
        ["entrada_quarto", Vector2(6.15, 4.30)],
        ["lateral_oeste", Vector2(6.15, 5.05)],
        ["mesa_cabeceira_oeste", Vector2(6.68, 5.12)],
        ["volta_lateral_oeste", Vector2(6.15, 4.30)],
        ["canto_sudoeste", Vector2(6.15, 3.66)],
        ["pe_da_cama", Vector2(7.65, 3.66)],
        ["corredor_leste", Vector2(8.83, 3.90)],
        ["frente_guarda_roupa", Vector2(8.83, 4.60)],
        ["mesa_cabeceira_leste", Vector2(8.65, 5.12)],
    ]
    var alcancados: Array = []
    var travou := ""
    Input.action_press("mover_frente")
    for trecho in rota:
        var alvo: Vector2 = trecho[1]
        var limite := 900
        var chegou := false
        for i in limite:
            var pos := Vector2(_jogador.global_position.x,
                -_jogador.global_position.z)
            if pos.distance_to(alvo) < 0.14:
                chegou = true
                break
            var d := alvo - pos
            # planta (x, y) -> Godot (x, -y): yaw do olhar p/ o alvo
            _jogador._yaw = atan2(-d.x, d.y)
            _jogador.rotation.y = _jogador._yaw
            await get_tree().physics_frame
        if chegou:
            alcancados.append(trecho[0])
        else:
            travou = trecho[0]
            break
    Input.action_release("mover_frente")
    _jogador.velocity = Vector3.ZERO
    await get_tree().physics_frame
    await get_tree().physics_frame
    # camera de 3a pessoa nao pode ficar dentro da parede/moveis
    var cam := _camera.global_position
    var camera_ok: bool = cam.x > 5.58 and cam.x < 9.92 \
        and -cam.z > 3.28 and -cam.z < 5.92 and cam.y > 0.3
    var pos_final := Vector2(_jogador.global_position.x,
        -_jogador.global_position.z)
    print("TESTE_QUARTO_CIRCULACAO alcancados=", alcancados.size(),
        "/", rota.size(), " travou=", travou,
        " pos_final=", pos_final, " camera_ok=", camera_ok,
        " camera=", cam, " ",
        "OK" if travou == "" and camera_ok else "FALHOU")
    _jogador.definir_visao(false, true)
    _filho.definir_ativo(true)

## Layout inicial (LAYOUT_INICIAL, fonte unica): video de 15 s
## sem a planta_2 (ela atravessava parede oeste, bancada e
## fogao) + mesa posta + escritorio montado no segundo quarto
## (escrivaninha com PC, cadeira e planta; a cama de solteiro
## fica no inventario e o filho dorme com a mae na cama casal).
func _montar_layout_video() -> void:
    for entrada in LAYOUT_INICIAL:
        if entrada[1] == null:
            _colocar_no_layout_original(entrada[0])
        else:
            _colocar_em(entrada[0], entrada[1], entrada[2])
    # micro-ondas assentado na bancada, nao no chao
    (_pecas["microondas"]["no"] as Node3D).position.y = 0.96
    _pecas["microondas"]["base_atual"] = 0.96

## Devolve todas as pecas ao inventario (testes/screenshots da casa
## vazia e o caminho p/ esvaziar a casa mobiliada).
func _esvaziar_casa() -> void:
    # direto, sem _devolver: nao conta como interacao do jogador
    # (a caixa de ajuda inicial continua visivel nos testes)
    if _posicionando != "":
        _cancelar_posicionamento(false)
    _carregando = ""
    _jogador.fator_velocidade = 1.0
    for id in _ordem_pecas:
        if _pecas[id]["colocada"]:
            _pecas[id]["colocada"] = false
            _pecas[id]["forma"].disabled = true
            (_pecas[id]["no"] as Node3D).visible = false
            _aplicar_overlay(id, null)

func _colocar_no_layout_original(id: String) -> void:
    var p: Dictionary = _pecas[id]
    var pos: Vector2 = p["centro_original"]
    for prefixo in AJUSTE_POSICAO:
        if id.begins_with(prefixo):
            pos += AJUSTE_POSICAO[prefixo]
    var no: Node3D = p["no"]
    no.position = B(pos.x, pos.y, p["altura_base"])
    no.rotation.y = float(AJUSTE_YAW.get(id, 0.0))
    no.visible = true
    p["yaw"] = no.rotation.y
    p["base_atual"] = p["altura_base"]
    p["colocada"] = true
    p["forma"].disabled = false
    _aplicar_overlay(id, null)

func _colocar_em(id: String, pos: Vector2, yaw: float) -> void:
    var p: Dictionary = _pecas[id]
    var no: Node3D = p["no"]
    no.position = B(pos.x, pos.y, p["altura_base"])
    no.rotation.y = yaw
    no.visible = true
    p["yaw"] = yaw
    p["base_atual"] = p["altura_base"]
    p["colocada"] = true
    p["forma"].disabled = false
    _aplicar_overlay(id, null)

func _mirar_de(pos: Vector2, alvo: Vector2, altura: float) -> String:
    # y=-0,05 e o repouso da capsula: sem queda apos o teleporte,
    # senao a mira desce e erra interruptor a 1,15 m
    _jogador.ir_para(B(pos.x, pos.y, -0.05), B(alvo.x, alvo.y, altura))
    if _cam_livre and _camera_livre_no:
        # K47: no modo inventario a mira e da camera livre
        # (olhos a 1,45 m no ponto de onde ela miraria)
        var de := B(pos.x, pos.y, 1.40)
        var para := B(alvo.x, alvo.y, altura)
        _camera_livre_no.global_position = de
        var d := para - de
        _livre_yaw = atan2(-d.x, -d.z)
        _livre_pitch = clampf(
            atan2(d.y, Vector2(d.x, d.z).length()),
            deg_to_rad(-75.0), deg_to_rad(75.0))
        _aplicar_camera_livre()
    await get_tree().physics_frame
    await get_tree().physics_frame
    _aviso_ate = 0.0
    _atualizar_mira()
    return _mirada

## Fecha (se aberta), confere mira/prompt e bloqueio, abre, confere
## passagem livre e interruptor (se dado), fecha e bloqueia de novo.
func _testar_porta(id: String, pos: Vector2, alvo: Vector2,
        raio_de: Vector2, raio_para: Vector2,
        pos_int := Vector2.ZERO, alvo_int := Vector2.ZERO,
        mira_int := "", pos_aberta := Vector2.ZERO) -> void:
    if _portas[id]["aberta"]:
        _jogador.ir_para(B(pos.x, pos.y, 0.15), B(alvo.x, alvo.y, 1.05))
        await get_tree().physics_frame
        _alternar_porta(id)
        await get_tree().create_timer(0.85).timeout
    var mira := await _mirar_de(pos, alvo, 1.05)
    var prompt_ok := _prompt.text.contains("abrir")
    var bloqueada := not _raio_passa(raio_de, raio_para)
    _alternar_porta(id)
    await get_tree().create_timer(0.85).timeout
    var livre := _raio_passa(raio_de, raio_para)
    var dados: Dictionary = _portas[id]["dados"]
    var dir0 := _direcao_folha(dados)
    var ang := float(dados["aberto"])
    var dir_aberta := Vector2(
        dir0.x * cos(ang) + dir0.y * sin(ang),
        -(-dir0.x * sin(ang) + dir0.y * cos(ang)))
    var dob: Vector2 = dados["dobradica"]
    var centro_aberta := dob + dir_aberta * _largura_folha(dados) * 0.5
    # folha que encosta na parede (quarto principal) so e mirável
    # de dentro do comodo: pos_aberta permite mirar de la
    var mira_aberta := await _mirar_de(
        pos_aberta if pos_aberta != Vector2.ZERO else pos,
        centro_aberta, 1.25)
    var prompt_fechar: bool = mira_aberta == "porta:" + id \
        and _prompt.text.contains("fechar")
    var int_ok := true
    if mira_int != "":
        int_ok = await _mirar_de(pos_int, alvo_int, 1.15) == mira_int
        await _mirar_de(pos, alvo, 1.05)
    _alternar_porta(id)
    await get_tree().create_timer(0.85).timeout
    var bloqueada2 := not _raio_passa(raio_de, raio_para)
    var ok: bool = mira == "porta:" + id and prompt_ok and prompt_fechar \
        and bloqueada and livre and bloqueada2 and int_ok \
        and not _portas[id]["aberta"]
    print("TESTE_PORTA ", id, " mira=", mira, " prompt_abrir=",
        prompt_ok, " prompt_fechar=", prompt_fechar,
        " fechada_bloqueia=", bloqueada, " aberta_passa=", livre,
        " refechada_bloqueia=", bloqueada2, " interruptor=", int_ok,
        " ", "OK" if ok else "FALHOU")

func _modo_teste_interacao() -> void:
    if not OS.get_cmdline_user_args().has("--teste-interacao"):
        return
    await get_tree().physics_frame
    await get_tree().physics_frame
    # 0) build nasce mobiliada (LAYOUT_INICIAL) com o filho na sala;
    # esvazia p/ rodar a suite classica da casa vazia/inventario
    var nasceu_mobiliada: bool = _contar_colocadas() == LAYOUT_INICIAL.size() \
        and _filho != null and _filho.is_in_group("filho_npc")
    print("TESTE_INTERACAO nasceu_mobiliada=", nasceu_mobiliada,
        " colocadas=", _contar_colocadas(), " ",
        "OK" if nasceu_mobiliada else "FALHOU")
    _esvaziar_casa()
    # 0) caixa de ajuda inicial visivel antes, some apos a 1a interacao
    _interagiu = false
    # HUD nova: ajuda nao nasce na tela (tela limpa); H abre
    # o overlay e a 1a interacao fecha
    var ajuda_antes: bool = not _hud_nova.ajuda_visivel() \
        and not _interagiu
    _hud_nova.definir_ajuda_visivel(true)
    # 1) casa vazia, porta fechada na mira. Check velho pos-
    # distancia 1,6 m: o spawn fica a 2,7 m da porta e a mira
    # curta (pedido do Lukas) nao alcanca -- aproxima p/ mirar.
    await _mirar_de(Vector2(-0.9, 1.05), Vector2(0.05, 1.05), 1.05)
    print("TESTE_INTERACAO mira_porta=", _mirada, " ",
        "OK" if _mirada == "porta:entrada" else "FALHOU")
    _alternar_porta("entrada")
    await get_tree().create_timer(0.9).timeout
    var angulo: float = (_portas["entrada"]["pivo"] as Node3D).rotation.y
    print("TESTE_INTERACAO porta_abriu angulo=", snappedf(angulo, 0.01), " ",
        "OK" if _portas["entrada"]["aberta"] and angulo < -1.5 else "FALHOU")
    print("TESTE_AJUDA_INICIAL antes=", ajuda_antes, " depois=",
        _hud_nova.ajuda_visivel(), " interagiu=", _interagiu, " ",
        "OK" if ajuda_antes and not _hud_nova.ajuda_visivel()
        and _interagiu else "FALHOU")
    # 2) interruptor da sala apaga e acende
    _alternar_luz("sala")
    var apagou: bool = not _luz_acesa["sala"] \
        and not (_luzes["sala"][0] as OmniLight3D).visible
    _alternar_luz("sala")
    print("TESTE_INTERACAO luz_sala apagou=", apagou, " reacendeu=",
        _luz_acesa["sala"], " ",
        "OK" if apagou and _luz_acesa["sala"] else "FALHOU")
    # 3) inventario abre direto (caixa inicial removida);
    # escolher sofa entra em posicionamento
    _abrir_inventario(true)
    print("TESTE_CAIXA_INVENTARIO abriu=", _inventario.visible,
        " caixa_inicial_removida=", _papel_raiz == null, " ",
        "OK" if _inventario.visible and _papel_raiz == null
        and _papel_usado else "FALHOU")
    _escolher_do_inventario("sofa")
    print("TESTE_CAIXA_INVENTARIO fechou_ao_posicionar=",
        not _inventario.visible, " ",
        "OK" if not _inventario.visible else "FALHOU")
    await _mirar_de(Vector2(3.4, 1.55), Vector2(2.1, 1.55), 0.1)
    _yaw = 0.0
    _seguir_fantasma()
    print("TESTE_INTERACAO fantasma_sofa pos=", _pecas["sofa"]["no"].global_position, " valido=", _fantasma_valido, " ",
        "OK" if _posicionando == "sofa" and _fantasma_valido else "FALHOU")
    _confirmar_posicionamento()
    print("TESTE_INTERACAO sofa_colocado=", _pecas["sofa"]["colocada"],
        " colocadas=", _contar_colocadas(), " ",
        "OK" if _pecas["sofa"]["colocada"] else "FALHOU")
    # 4) fantasma contra a parede fica invalido e cancelar devolve
    _iniciar_posicionamento("planta_2")
    await _mirar_de(Vector2(0.55, 4.35), Vector2(-1.0, 4.35), 0.1)
    _yaw = 0.0
    _seguir_fantasma()
    var invalido: bool = not _fantasma_valido
    _cancelar_posicionamento(false)
    print("TESTE_INTERACAO fantasma_parede_invalido=", invalido,
        " cancelou=", _posicionando == "", " ",
        "OK" if invalido and _posicionando == "" else "FALHOU")
    # 5) pegar, mover, girar e soltar o sofa; depois devolver com F
    _pegar("sofa")
    _yaw -= deg_to_rad(90.0)
    _jogador.ir_para(B(2.3, 3.1, 0.15), B(2.3, 1.4, 0.6))
    for i in 30:
        _seguir_carregada()
    _tentar_soltar()
    var moveu: bool = _carregando == "" \
        and absf(wrapf(_pecas["sofa"]["yaw"], -PI, PI)) > 1.2
    print("TESTE_INTERACAO pegar_mover_girar_soltar=", moveu, " ",
        "OK" if moveu else "FALHOU")
    _devolver("sofa")
    print("TESTE_INTERACAO devolveu colocadas=", _contar_colocadas(), " ",
        "OK" if _contar_colocadas() == 0 else "FALHOU")
    # 6) rota com algumas pecas colocadas continua livre
    # layout de teste que mantem a circulacao (sofa na parede sul;
    # o layout original bloqueava a entrada e a cozinha)
    _colocar_em("sofa", Vector2(2.3, 0.75), PI / 2.0)
    _colocar_em("mesa_centro", Vector2(2.3, 1.8), PI / 2.0)
    _colocar_em("poltrona", Vector2(3.9, 0.75), 0.0)
    _colocar_no_layout_original("mesa_jantar")
    _colocar_no_layout_original("cadeira_jantar_1")
    _colocar_no_layout_original("cadeira_jantar_2")
    _colocar_no_layout_original("cama_casal")
    _testar_rotas("montada")
    # 7) geladeira e micro-ondas: total do catalogo, colocar/pegar;
    # micro-ondas assenta na bancada (0,96) e tambem no chao (0)
    # encenacao: esvazia direto (devolver a mesa de centro com
    # objetos em cima recusa desde a Correcao B3)
    _esvaziar_casa()
    # fonte unica: catalogo moveis.json - PECAS_REMOVIDAS
    # (estante fora por decisao do Lukas; check velho cravava 25)
    print("TESTE_INTERACAO inventario_pecas=", _pecas.size(),
        " esperado=", _total_pecas_esperado, " ",
        "OK" if _pecas.size() == _total_pecas_esperado
        else "FALHOU")
    # geladeira no final do L: ponta sul da perna leste, frente p/ oeste
    var gel_valida: bool = _posicao_valida("geladeira",
        B(GELADEIRA_FIM_L.x, GELADEIRA_FIM_L.y, 0.0), -PI / 2.0)
    _iniciar_posicionamento("geladeira")
    await _mirar_de(Vector2(2.55, GELADEIRA_FIM_L.y),
        Vector2(GELADEIRA_FIM_L.x, GELADEIRA_FIM_L.y), 0.1)
    _yaw = -PI / 2.0
    _seguir_fantasma()
    _confirmar_posicionamento()
    var gel_pos: Vector3 = (_pecas["geladeira"]["no"] as Node3D).global_position
    var gel_ok: bool = _pecas["geladeira"]["colocada"] and gel_valida \
        and absf(gel_pos.y) < 0.02 \
        and Vector2(gel_pos.x, -gel_pos.z).distance_to(GELADEIRA_FIM_L) < 0.35
    print("TESTE_INTERACAO geladeira_fim_do_L=", gel_ok, " pos=", gel_pos,
        " valida=", gel_valida, " ", "OK" if gel_ok else "FALHOU")
    _testar_rotas("geladeira_L")
    # micro-ondas assenta no tampo da perna leste do L (0,96)
    _iniciar_posicionamento("microondas")
    await _mirar_de(Vector2(2.9, 4.9), Vector2(4.10, 4.90), 0.96)
    _yaw = -PI / 2.0
    _seguir_fantasma()
    var micro_y: float = (_pecas["microondas"]["no"] as Node3D).global_position.y
    _confirmar_posicionamento()
    var micro_ok: bool = _pecas["microondas"]["colocada"] \
        and absf(micro_y - 0.96) < 0.03
    print("TESTE_INTERACAO microondas_na_bancada y=", snappedf(micro_y, 0.01),
        " ", "OK" if micro_ok else "FALHOU")
    _pegar("microondas")
    _jogador.ir_para(B(2.2, 3.4, 0.15), B(2.2, 4.6, 0.1))
    for i in 30:
        _seguir_carregada()
    _tentar_soltar()
    var micro_chao: bool = _carregando == "" \
        and absf((_pecas["microondas"]["no"] as Node3D).global_position.y) < 0.02
    print("TESTE_INTERACAO microondas_no_chao=", micro_chao, " ",
        "OK" if micro_chao else "FALHOU")
    _devolver("microondas")
    _devolver("geladeira")
    print("TESTE_INTERACAO geladeira_micro_devolvidos colocadas=",
        _contar_colocadas(), " ",
        "OK" if _contar_colocadas() == 0 else "FALHOU")
    # 8) portas: mira/prompt, abrir, passar, fechar, bloquear,
    # interruptor acessivel e recusa com jogador no giro da folha
    await _testar_porta("entrada", Vector2(-1.3, 1.05),
        Vector2(0.05, 1.05), Vector2(-0.8, 1.05), Vector2(0.8, 1.05))
    await _testar_porta("banheiro", Vector2(4.95, 1.6),
        Vector2(5.5, 1.6), Vector2(5.0, 1.6), Vector2(6.4, 1.6))
    # interruptor do banheiro no corredor, lado da fechadura
    var mira_int := await _mirar_de(Vector2(4.9, 2.18),
        Vector2(5.41, 2.18), 1.15)
    print("TESTE_PORTA interruptor_banheiro mira=", mira_int, " ",
        "OK" if mira_int == "interruptor:banheiro" else "FALHOU")
    # jogador no giro: fechar o banheiro de dentro, colado na folha
    _alternar_porta("banheiro")
    await get_tree().create_timer(0.85).timeout
    _jogador.ir_para(B(6.0, 1.55, 0.15), B(5.5, 1.2, 1.05))
    await get_tree().physics_frame
    var recusou: bool = not _alternar_porta("banheiro") \
        and _portas["banheiro"]["aberta"]
    print("TESTE_PORTA giro_bloqueado recusou=", recusou, " ",
        "OK" if recusou else "FALHOU")
    _jogador.ir_para(B(4.95, 1.6, 0.15), B(5.5, 1.6, 1.05))
    await get_tree().physics_frame
    _alternar_porta("banheiro")
    await get_tree().create_timer(0.85).timeout
    print("TESTE_PORTA banheiro_fechou_depois ",
        "OK" if not _portas["banheiro"]["aberta"] else "FALHOU")
    await _testar_porta("quarto_principal", Vector2(4.95, 4.3),
        Vector2(5.5, 4.3), Vector2(5.0, 4.3), Vector2(6.4, 4.3),
        Vector2(6.1, 3.72), Vector2(5.59, 3.72),
        "interruptor:quarto_principal", Vector2(6.4, 4.6))
    await _testar_porta("quarto_2", Vector2(8.4, 3.85),
        Vector2(8.4, 3.2), Vector2(8.4, 3.9), Vector2(8.4, 2.3),
        Vector2(7.82, 2.30), Vector2(7.82, 3.11),
        "interruptor:quarto_2")
    # 9) cenario de jogo: salvar/carregar, fantasma sem visao,
    # nao colocar sobre o jogador, gato desvia, exterior sem luz
    _colocar_em("sofa", Vector2(2.3, 0.75), PI / 2.0)
    var salvou := salvar_layout("user://teste_layout.json")
    _devolver("sofa")
    var carregou := carregar_layout("user://teste_layout.json")
    var layout_ok: bool = salvou and carregou \
        and _pecas["sofa"]["colocada"] and _contar_colocadas() == 1
    print("TESTE_JOGO salvar_carregar_layout=", layout_ok, " ",
        "OK" if layout_ok else "FALHOU")
    _devolver("sofa")
    # fantasma atras da parede oeste: sem linha de visao, invalido
    _iniciar_posicionamento("poltrona")
    _jogador.ir_para(B(-1.6, 3.0, 0.15), B(1.2, 3.0, 0.05))
    _yaw = 0.0
    _seguir_fantasma()
    var sem_visao: bool = _fantasma_sem_visao and not _fantasma_valido
    print("TESTE_JOGO fantasma_sem_visao=", sem_visao, " ",
        "OK" if sem_visao else "FALHOU")
    _cancelar_posicionamento(false)
    # posicao sobre o jogador e invalida
    _jogador.ir_para(B(2.3, 1.8, -0.05), B(4.0, 1.8, 1.0))
    await get_tree().physics_frame
    var sobre_jogador := not _posicao_valida("sofa",
        B(2.3, 1.8, 0.0), 0.0)
    print("TESTE_JOGO nao_coloca_sobre_jogador=", sobre_jogador, " ",
        "OK" if sobre_jogador else "FALHOU")
    # gato do Lukas rigado: 26 ossos, 5 animacoes, API de pose;
    # e grafo respeitando porta fechada/aberta
    var anims_gato: Array = _gato.lista_animacoes()
    var gato_ok: bool = _gato.ossos() == 26 \
        and anims_gato.size() == 5 \
        and _gato.tocar_animacao(&"sentar") \
        and _gato.animacao_atual() == &"sentar" \
        and _gato._rota("corredor_sul", "banheiro").is_empty()
    _gato.parar_animacao()
    _alternar_porta("banheiro")
    await get_tree().create_timer(0.85).timeout
    gato_ok = gato_ok and not _gato._rota(
        "corredor_sul", "banheiro").is_empty()
    _alternar_porta("banheiro")
    await get_tree().create_timer(0.85).timeout
    print("TESTE_GATO_RIG ossos=", _gato.ossos(), " anims=", anims_gato, " porta_e_api=", gato_ok, " ",
        "OK" if gato_ok else "FALHOU")
    # fora de casa nao e comodo com luz
    _jogador.ir_para(B(-2.7, 1.05, -0.05), B(0.1, 1.05, 1.05))
    await get_tree().physics_frame
    var exterior_ok: bool = _comodo_atual() == "exterior"
    print("TESTE_JOGO comodo_exterior=", exterior_ok, " ",
        "OK" if exterior_ok else "FALHOU")
    # 10) terceira pessoa: mira do centro da tela continua pegando a
    # porta, e a camera nao atravessa a parede oeste (SpringArm).
    # Sai do modo inventario antes: com a camera livre K47 ativa
    # a mira lia a porta do quarto_2 estando na entrada
    # (auditoria 2026-12-29, estado vazado da suite).
    if _modo_inventario or _cam_livre:
        _desativar_modo_inventario()
    _jogador.definir_visao(true, true)
    _jogador.ir_para(B(-1.3, 1.05, -0.05), B(0.05, 1.05, 1.05))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var mira_terceira := _mirada
    _jogador.ir_para(B(0.55, 3.0, -0.05), B(4.0, 3.0, 1.2))
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    var camera_dentro: bool = _camera.global_position.x > 0.05
    var camera_x_sala: float = _camera.global_position.x
    _jogador.definir_visao(false, true)
    _jogador.ir_para(B(-1.3, 1.05, -0.05), B(0.05, 1.05, 1.05))
    await get_tree().physics_frame
    _atualizar_mira()
    var mira_primeira := _mirada
    # 11) filho NPC: passeio, olhar/seguir a mae e volta pra casa
    await _testar_filho_comportamento()
    await _testar_filho_sentado()
    await _testar_rotinas()
    await _testar_circulacao_quarto()
    print("TESTE_VISAO_INTERACAO mira_terceira=", mira_terceira,
        " camera_dentro_da_sala=", camera_dentro,
        " camera_x=", snappedf(camera_x_sala, 0.01),
        " mira_primeira=", mira_primeira, " ",
        "OK" if mira_terceira == "porta:entrada" and camera_dentro
        and mira_primeira == "porta:entrada" else "FALHOU")
    # 12) evento da campainha (sequencial, sem brigar com a
    # validacao assincrona pela porta/mae)
    await _testar_visita_campainha()
    # 13) vaso completo: tampa, senta, levanta, descarga, fecha
    await _testar_vaso()
    # 13b) banheiro acessivel como jogador: dirige com input real
    # ate vaso/pia/espelho/gaveta/box/chuveiro e aperta E de
    # verdade (print do Lukas 2026-12-26: vaso e chuveiro nao
    # estavam acessiveis, mesmo com TESTE_VASO via API passando)
    await _testar_banheiro_acesso()
    # 14) PC do escritorio: menu Trabalhar/Sair, senta e trabalha
    await _testar_pc()
    # 15) Fase B: movel so com modo inventario (B1) e TV so com
    # controle na mao (B2), com tecla de verdade (E/I/F)
    await _testar_fase_b()
    # 16) Fase C: rotina completa de cozinhar C1-C9 numa sessao
    await _testar_fase_c()
    # 17) Correcoes dos avaliadores das Fases B e C (bordas)
    await _testar_correcoes_bc()
    # 18) Fase D: logica do dia D1-D8 (ativa e desativa o dia)
    await _testar_fase_d()
    # 19) Fase E: save pelo celular (E1) + registro (E2)
    await _testar_fase_e()
    # 20) Fase J: roupa do filho, espelho, mercado de taxi
    await _testar_fase_j()
    # 21) regressao dos 5 bugs do playtest de 2026-12-27 (no
    # fim, sequencial: _validar roda concorrente com a suite)
    await _testar_bugfix_2026_12_27()
    # 22) Onda 2 (K13 TV/K26 danca/K23 desenho): checks do
    # modulo tv_danca_desenho.gd, que restaura o estado
    var onda2: Dictionary = _fase_a.tv_danca_desenho().testar()
    for nome_check in onda2:
        print("TESTE_ONDA2_", String(nome_check).to_upper(),
            " ", onda2[nome_check], " ",
            "OK" if onda2[nome_check] else "FALHOU")
    # 23) Onda 3 Agente A (K4 brinquedos/K25 guardar com
    # elogio/K10 roupa suja): checks do modulo
    # brinquedos_roupa.gd, que restaura o estado
    var onda3a: Dictionary = await _fase_a \
        .brinquedos_roupa().testar()
    for nome_check in onda3a:
        print("TESTE_ONDA3A_", String(nome_check).to_upper(),
            " ", onda3a[nome_check], " ",
            "OK" if onda3a[nome_check] else "FALHOU")
    # 24) K5 sujeira/vassoura: acumular/teto/varrer/save
    var k5_ok: bool = _casa.testar_k5()
    print("TESTE_K5_SUJEIRA acumular_teto_varrer_save=",
        k5_ok, " ", "OK" if k5_ok else "FALHOU")
    print("TESTE_INTERACAO_FIM")
    get_tree().quit()

## Vistas do refino 2026-12-26 (prova visual): reaplicadas apos
## a espera porque a validacao assincrona mexe no estado.
func _preparar_vista_refino(vista: String) -> void:
    if _ajuda:
        _ajuda.visible = false
    if _legenda:
        _legenda.visible = false
    if _titulo:
        _titulo.visible = false
    if _prompt:
        _prompt.visible = false
    match vista:
        "banheiro_interativo":
            _alternar_porta("banheiro")
            _casa.preparar_foto("banheiro")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(7.10, 2.55, -0.05), B(6.05, 0.25, 0.85))
        "chuveiro_ligado":
            _alternar_porta("banheiro")
            _casa.preparar_foto("banheiro")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(7.15, 1.55, -0.05), B(6.05, 2.85, 1.15))
        "guarda_roupa":
            _alternar_porta("quarto_principal")
            _casa.preparar_foto("quarto")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(7.35, 4.60, 0.15), B(9.65, 4.60, 1.05))
        "escritorio":
            _alternar_porta("quarto_2")
            _casa.preparar_foto("escritorio")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(9.45, 2.75, 0.15), B(8.25, 0.45, 0.80))
        "sala_interativa":
            _alternar_porta("entrada")
            _casa.preparar_foto("sala")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.70, 3.10, 0.15), B(4.05, 1.15, 0.70))
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(0.55, 1.05))
            _filho.congelar_animacao(0.0, 0.0)
        "mae_sentada_lado":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _sentar("sofa")
            if _sentar_tween:
                _sentar_tween.custom_step(3.0)
            _jogador.congelar_acao(&"sentar", 4.0)
            _jogador.global_position.y = 0.505 - CONTATO_SENTAR_MAE
            # camera ao sul olhando p/ norte: perfil dela no sofa
            _jogador._yaw = 0.55
            _jogador.rotation.y = 0.55
            _jogador.modelo.rotation.y = -PI / 2.0 - 0.55
            _jogador.pivo.rotation.x = -0.12
            _jogador.braco.spring_length = 1.55
        "mae_cadeira_lado":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _sentar("cadeira_jantar_1")
            if _sentar_tween:
                _sentar_tween.custom_step(3.0)
            _jogador.congelar_acao(&"sentar", 4.0)
            _jogador.global_position.y = 0.537 - CONTATO_SENTAR_MAE
            # camera a leste olhando p/ oeste: perfil na cadeira
            _jogador._yaw = PI / 2.0
            _jogador.rotation.y = PI / 2.0
            _jogador.modelo.rotation.y = -PI / 2.0
            _jogador.pivo.rotation.x = -0.12
            _jogador.braco.spring_length = 2.2
        "mae_filho_cama":
            _alternar_porta("quarto_principal")
            _jogador.definir_visao(true, true)
            _deitada_em = "cama_casal"
            _posicionar_deitada()
            _jogador.congelar_acao(&"deitar", 1.0)
            _jogador.set_expressao(&"exausta")
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            var cama: Dictionary = _pecas["cama_casal"]
            var centro: Vector3 = (cama["no"] as Node3D) \
                .global_position
            _filho.forcar_dormindo(centro, float(cama["yaw"]))
            _filho.congelar_acao(&"deitar", 1.0)
            if _cobertor:
                _cobertor.visible = true
                _cobertor.position = Vector3.ZERO
            if _cobertor_filho:
                _cobertor_filho.visible = true
        "mae_roupa_xadrez", "mae_roupa_listrado", "mae_roupa_floral":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            _jogador.congelar_animacao(0.0, 0.0)
            _jogador.braco.spring_length = 2.3
            _jogador.modelo.rotation.y = 0.0
            _jogador.pivo.rotation.x = -0.08
            var indice: int = {"mae_roupa_xadrez": 2,
                "mae_roupa_listrado": 3,
                "mae_roupa_floral": 4}[vista]
            _jogador.trocar_roupa(indice)

## Fotos de validacao da HUD nova: --hud-foto-dir=<pasta>
## captura limpa/celular/status/inventario/pausa/ajuda/touch
## no mesmo angulo e imprime draw calls (delta HUD on/off).
func _modo_hud_foto() -> void:
    var dir := ""
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--hud-foto-dir="):
            dir = a.trim_prefix("--hud-foto-dir=")
    if dir == "" or _hud_nova == null:
        return
    _rodar_hud_fotos(dir)


func _rodar_hud_fotos(dir: String) -> void:
    DirAccess.make_dir_recursive_absolute(dir)
    if _diretor:
        _diretor.habilitado = false
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    if _logica:
        _logica.iniciar_campanha()
        _logica._atualizar_celular(true)
    await get_tree().create_timer(0.9).timeout
    if _logica:
        _logica.set_process(false)
    _deitada_em = ""
    _jogador.definir_deitada(false)
    _jogador.ir_para(B(1.2, 3.2, 0.15), B(5.2, 2.6, 0.9))
    await get_tree().create_timer(0.4).timeout
    await _foto_hud(dir, "sem_hud", func() -> void:
        _hud_nova.definir_visivel(false))
    _hud_nova.definir_visivel(true)
    await _foto_hud(dir, "limpa", func() -> void: pass)
    await _foto_hud(dir, "celular", func() -> void:
        _alternar_celular_hud())
    _fechar_celular()
    await _foto_hud(dir, "status", func() -> void:
        _hud_nova.definir_status_visivel(true))
    _hud_nova.definir_status_visivel(false)
    await _foto_hud(dir, "inventario", func() -> void:
        _abrir_inventario()
        get_tree().paused = false)  # draw real p/ medir
    _fechar_inventario()
    await _foto_hud(dir, "pausa", func() -> void:
        _alternar_pausa())
    _fechar_pausa()
    await _foto_hud(dir, "ajuda", func() -> void:
        _hud_nova.definir_ajuda_visivel(true))
    _hud_nova.definir_ajuda_visivel(false)
    await _foto_hud(dir, "touch", func() -> void:
        _hud_nova.definir_modo_touch(true)
        _hud_nova._joy_base.position = Vector2(90, 430)
        _hud_nova._joy_thumb.position = Vector2(126, 466)
        _hud_nova._joy_base.visible = true
        _hud_nova._joy_thumb.visible = true)
    print("HUD_FOTO_FIM dir=", dir)
    get_tree().quit()


func _foto_hud(dir: String, nome: String,
        preparar: Callable) -> void:
    preparar.call()
    await get_tree().create_timer(0.55).timeout
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    var erro := img.save_png(dir.path_join(nome + ".png"))
    var draws_com := int(Performance.get_monitor(
        Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    # delta honesto da HUD: mesmo frame, HUD escondida
    var hud_visivel: bool = _hud_nova.visible
    _hud_nova.definir_visivel(false)
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var draws_sem := int(Performance.get_monitor(
        Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    _hud_nova.definir_visivel(hud_visivel)
    print("HUD_FOTO ", nome, " erro=", erro,
        " draw_calls=", draws_com,
        " delta_hud=", draws_com - draws_sem)


## Prop de prova das vistas de segurar (item 2): sem ele nao
## da p/ julgar dedo em volta nem assentamento (veredito
## 2026-12-27). Filho do Modelo, centrado na posicao REAL
## da mao ja posada (pose_bracos.estado, espaco do modelo):
## se o alvo da pose mudar, o prop acompanha a mao. So foto:
## nao entra no jogo nem no save.
func _encenar_prop_foto(modelo: Node3D, centro: Vector3,
        tipo: String) -> void:
    var raiz := Node3D.new()
    raiz.name = "PropFoto_" + tipo
    raiz.position = centro
    modelo.add_child(raiz)
    var pecas: Array = []
    match tipo:
        "copo":  # na palma da direita, dedos em volta
            pecas = [[CylinderMesh.new(), Vector3.ZERO,
                Color(0.25, 0.45, 0.85)]]
            (pecas[0][0] as CylinderMesh).top_radius = 0.034
            (pecas[0][0] as CylinderMesh).bottom_radius = 0.028
            (pecas[0][0] as CylinderMesh).height = 0.095
            (pecas[0][0] as CylinderMesh).radial_segments = 12
        "panela":  # entre as duas maos, alcas nas palmas
            pecas = [[CylinderMesh.new(), Vector3.ZERO,
                    Color(0.55, 0.58, 0.62)],
                [BoxMesh.new(), Vector3(-0.155, -0.01, 0),
                    Color(0.16, 0.15, 0.18)],
                [BoxMesh.new(), Vector3(0.155, -0.01, 0),
                    Color(0.16, 0.15, 0.18)]]
            (pecas[0][0] as CylinderMesh).top_radius = 0.135
            (pecas[0][0] as CylinderMesh).bottom_radius = 0.12
            (pecas[0][0] as CylinderMesh).height = 0.09
            (pecas[0][0] as CylinderMesh).radial_segments = 16
            for i in [1, 2]:
                (pecas[i][0] as BoxMesh).size = \
                    Vector3(0.05, 0.018, 0.03)
        "bola":  # brinquedo entre as maos do filho
            pecas = [[SphereMesh.new(), Vector3.ZERO,
                Color(0.85, 0.28, 0.25)]]
            (pecas[0][0] as SphereMesh).radius = 0.10
            (pecas[0][0] as SphereMesh).height = 0.20
            (pecas[0][0] as SphereMesh).radial_segments = 16
            (pecas[0][0] as SphereMesh).rings = 8
    for peca in pecas:
        var mi := MeshInstance3D.new()
        mi.mesh = peca[0]
        mi.position = peca[1]
        var mat := StandardMaterial3D.new()
        mat.albedo_color = peca[2]
        mat.roughness = 0.5
        mi.material_override = mat
        raiz.add_child(mi)


func _modo_screenshot() -> void:
    var vista := ""
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--screenshot="):
            vista = a.trim_prefix("--screenshot=")
    if vista == "":
        return
    match vista:
        "entrada":
            _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
        "vazia":
            _esvaziar_casa()
            _alternar_porta("entrada")
            _jogador.ir_para(B(0.7, 3.1, 0.15), B(4.3, 4.7, 0.8))
        "inventario":
            _alternar_porta("entrada")
            _jogador.ir_para(B(1.35, 3.45, 0.15),
                B(PAPEL_POS.x, PAPEL_POS.y, 0.8))
            _abrir_inventario()
        "fantasma":
            _esvaziar_casa()
            _alternar_porta("entrada")
            _jogador.ir_para(B(3.6, 1.55, 0.15), B(2.1, 1.55, 0.05))
            _iniciar_posicionamento("sofa")
            _yaw = 0.0
            _seguir_fantasma()
        "montada":
            _alternar_porta("entrada")
            for id in _ordem_pecas:
                _colocar_no_layout_original(id)
            _jogador.ir_para(B(0.55, 4.65, 0.15), B(4.2, 1.3, 0.8))
        "cozinha_vazia":
            _esvaziar_casa()
            _alternar_porta("entrada")
            _jogador.ir_para(B(0.75, 3.2, 0.15), B(3.7, 5.4, 1.0))
        "porta_entrada_aberta":
            _alternar_porta("entrada")
            _jogador.ir_para(B(-2.2, 1.05, 0.15), B(1.2, 1.35, 1.0))
        "porta_interna":
            _jogador.ir_para(B(4.72, 3.62, 0.15), B(5.55, 4.38, 1.45))
        "porta_quarto2":
            _alternar_porta("quarto_principal")
            _alternar_porta("quarto_2")
            _jogador.ir_para(B(8.35, 4.35, 0.15), B(8.45, 2.7, 1.0))
        "banheiro":
            _alternar_porta("banheiro")
            _jogador.ir_para(B(6.95, 2.82, -0.05), B(6.35, 0.30, 0.85))
        "banheiro_vaso_prompt":
            # prova do acesso: prompt do vaso visivel mirando ele
            _alternar_porta("banheiro")
            if _ajuda:
                _ajuda.visible = false
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(7.02, 1.42, -0.05),
                B(7.02, 0.54, 0.46))
        "banheiro_box_prompt":
            # prova do acesso: porta do box fechada com prompt
            _alternar_porta("banheiro")
            if _ajuda:
                _ajuda.visible = false
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(6.20, 1.55, -0.05),
                B(6.38, 2.20, 1.10))
        "banheiro_chuveiro_dentro":
            # prova do acesso: dentro do box, porta aberta,
            # chuveiro ligado e prompt visivel
            _alternar_porta("banheiro")
            if _ajuda:
                _ajuda.visible = false
            _casa.alternar("banheiro_porta_box", true)
            _casa.alternar("banheiro_chuveiro", true)
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(6.12, 2.55, -0.05),
                B(6.05, 3.02, 1.12))
        "interruptor":
            _jogador.ir_para(B(7.82, 2.30, -0.05), B(7.82, 3.11, 1.15))
        "k46_snap":
            # K46: mirando ao lado da xicara, snap destaca
            # verde + ponto "+" verde + prompt de pegar
            _jogador.definir_visao(false, true)
            _rotina.colocar_em("xicara_mae", "bancada",
                Vector3(2.60, 0.97, -5.60))
            _rotina.colocar_em("copo_mae", "bancada",
                Vector3(2.95, 0.97, -5.60))
            _jogador.ir_para(Vector3(2.60, 0.05, -4.55),
                Vector3(2.70, 1.00, -5.60))
        "k46_fantasma":
            # K46: xicara na mao, fantasma verde encaixado
            # no ima do escorredor antes do E
            _jogador.definir_visao(false, true)
            _rotina.colocar_em("xicara_mae", "bancada",
                Vector3(2.60, 0.97, -5.60))
            _rotina.pegar("xicara_mae")
            _jogador.ir_para(Vector3(2.30, 0.05, -4.70),
                Vector3(2.30, 0.97, -5.55))
        "braco_1a_segurando":
            # braco em 1a (2026-12-29): xicara na mao na
            # bancada, mesma camera da vista sem operacao
            _jogador.definir_visao(false, true)
            _rotina.colocar_em("xicara_mae", "bancada",
                Vector3(2.60, 0.97, -5.60))
            _rotina.pegar("xicara_mae")
            _jogador.ir_para(Vector3(2.60, 0.05, -4.80),
                Vector3(2.60, 1.00, -5.60))
        "braco_1a_sem_operacao":
            # mesma camera, maos livres: nada tampa o quadro
            _jogador.definir_visao(false, true)
            _rotina.colocar_em("xicara_mae", "bancada",
                Vector3(2.60, 0.97, -5.60))
            _jogador.ir_para(Vector3(2.60, 0.05, -4.80),
                Vector3(2.60, 1.00, -5.60))
        "braco_1a_gesto":
            # gesto de mexer a panela congelado em 1a pessoa
            _jogador.definir_visao(false, true)
            _jogador.ir_para(Vector3(2.60, 0.05, -4.80),
                Vector3(2.60, 1.00, -5.60))
            _jogador.congelar_pose_bracos(&"mexer_panela")
        "sala_tv_longe":
            # distancia de selecao: da sala mirando a TV sem
            # o controle, nenhum prompt de selecao acende
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(1.35, 1.48, 0.05),
                B(4.08, 1.55, 1.16))
        "k45_receita":
            # K45: 3a pessoa na mesa, panela da omelete nas
            # duas maos sobre o prato do filho, gesto de
            # servir congelado e prompt nomeando a preferida
            _rotina.preparar_foto("k45_receita")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(Vector3(2.10, 0.05, -2.95),
                Vector3(2.48, 0.85, -3.91))
            _jogador.congelar_pose_bracos(
                &"servir_cozinha")
        "k47_camera_livre":
            # K47: mae parada na sala, camera livre em 1a
            # pessoa mirando o sofa (prompt de pegar)
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.30, 2.60, 0.05),
                B(1.16, 1.48, 0.45))
            _abrir_inventario()
            _fechar_inventario()
            _camera_livre_no.global_position = \
                Vector3(2.90, 1.75, -3.30)
            var d47 := Vector3(1.16, 0.45, -1.48) \
                - _camera_livre_no.global_position
            _livre_yaw = atan2(-d47.x, -d47.z)
            _livre_pitch = clampf(atan2(d47.y,
                Vector2(d47.x, d47.z).length()),
                deg_to_rad(-75.0), deg_to_rad(75.0))
            _aplicar_camera_livre()
            _aviso_ate = 0.0
            _atualizar_mira()
        "k47_status_ctrl":
            # K47: status rapido do CTRL segurado
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.30, 2.60, 0.05),
                B(3.90, 1.20, 0.90))
            _hud_nova.definir_status_ctrl(true)
        "sala":
            _alternar_porta("entrada")
            _jogador.ir_para(B(0.7, 3.1, 0.15), B(3.9, 0.2, 0.9))
        "quarto_principal":
            _alternar_porta("quarto_principal")
            _jogador.ir_para(B(6.15, 3.7, 0.15), B(9.4, 5.3, 0.9))
        "quarto_passagem":
            # mae no pe da cama em 3a pessoa, indo p/ o guarda-roupa
            # (o ponto do print do Lukas que travava)
            _alternar_porta("quarto_principal")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(6.9, 3.66, 0.15), B(9.4, 4.6, 0.9))
            _jogador.congelar_animacao(1.0, 0.62)
        "quarto_2":
            _alternar_porta("quarto_principal")
            _alternar_porta("quarto_2")
            _jogador.ir_para(B(9.45, 2.75, 0.15), B(7.65, 0.35, 0.8))
        "luzes_apagadas":
            _esvaziar_casa()
            _alternar_porta("entrada")
            for comodo in _luzes:
                _definir_luz(comodo, false)
            _jogador.ir_para(B(0.7, 3.1, 0.15), B(4.3, 4.7, 0.8))
        "exterior":
            _jogador.ir_para(B(-3.9, 4.6, 0.15), B(2.5, 1.2, 1.2))
        "mae_primeira_sala":
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.3, 1.5, 0.15), B(2.5, 4.6, 0.95))
        "mae_terceira_sala":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
        "mae_terceira_cozinha":
            _esvaziar_casa()
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.1, 4.45, 0.15), B(4.15, 5.15, 1.2))
        "mae_terceira_corredor":
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(5.02, 2.55, 0.15), B(5.02, 5.4, 1.0))
        "mae_idle_terceira":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            _jogador.congelar_animacao(0.0, 0.0)
        "mae_andando_terceira":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            # meio do ciclo walk: pernas separadas, bracos balancando
            _jogador.congelar_animacao(1.0, 0.62)
        "mae_correndo_terceira":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            # meio do ciclo correr: voo, bracos dobrados
            _jogador.congelar_animacao(2.0, 0.35)
        "mae_idle_visita":
            # idle do NPC feminino (A-pose) retargetado na mae
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            _jogador.congelar_acao(&"idle_visita", 4.0)
        "mae_rosto_neutra", "mae_rosto_cansada", "mae_rosto_exausta", \
        "mae_rosto_piscando", "mae_rosto_feliz":
            # rosto em textura de frente: terceira pessoa com a
            # camera perto e o modelo virado para a camera
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            _jogador.congelar_animacao(0.0, 0.0)
            _jogador.get_node("Expressao").definir_piscar_ativo(false)
            _jogador.set_expressao(StringName(
                vista.trim_prefix("mae_rosto_")))
        "filho_rosto_neutra", "filho_rosto_feliz", "filho_rosto_rindo", \
        "filho_rosto_chorando", "filho_rosto_manhoso", \
        "filho_rosto_sonolento", "filho_rosto_bravo", \
        "filho_rosto_piscando":
            # rosto do filho em textura de frente: primeira pessoa
            # perto, filho virado para a camera
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.55, 1.55, 0.15), B(3.55, 1.55, 0.72))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(2.55, 1.55))
            _filho.congelar_animacao(0.0, 0.0)
            _filho.get_node("Expressao").definir_piscar_ativo(false)
            _filho.set_expressao(StringName(
                vista.trim_prefix("filho_rosto_")))
        "mae_e_filho_sala":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.45, 3.20, 0.15), B(4.30, 2.60, 1.15))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(2.45, 3.20))
            _filho.congelar_animacao(0.0, 0.0)
        "filho_sentado", "filho_pulando", "filho_bravo":
            # acoes novas do filho anime de frente, primeira pessoa;
            # sentado e no sofa (ponta norte), pernas balancando
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.get_node("Expressao").definir_piscar_ativo(false)
            if vista == "filho_sentado":
                _jogador.ir_para(B(3.15, 1.48, 0.15),
                    B(1.24, 1.48, 0.45))
                _filho.ir_para_ponto(Vector2(1.24, 1.48),
                    Vector2(3.15, 1.48))
                _filho.global_position.y = 0.505 - 0.245
                _filho.sentado_em = "sofa"
                _filho.set_expressao(&"feliz")
                _filho.congelar_acao(&"sentar_cadeira", 3.5)
            else:
                _jogador.ir_para(B(2.35, 1.55, 0.15),
                    B(3.55, 1.55, 0.55))
                _filho.ir_para_ponto(Vector2(3.55, 1.55),
                    Vector2(2.35, 1.55))
            if vista == "filho_pulando":
                _filho.set_expressao(&"rindo")
                _filho.congelar_acao(&"pular", 0.72)
            else:
                _filho.set_expressao(&"bravo")
                _filho.congelar_acao(&"bravo", 4.0)
        "filho_quarto":
            _alternar_porta("quarto_principal")
            _alternar_porta("quarto_2")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(9.30, 2.70, 0.15), B(8.55, 1.65, 0.65))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(8.55, 1.65),
                Vector2(9.35, 2.65))
            _filho.congelar_animacao(0.0, 0.0)
        "casa_mobiliada":
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.70, 3.10, 0.15), B(4.0, 1.7, 0.85))
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(0.55, 1.05))
            _filho.congelar_animacao(0.0, 0.0)
        "rotinas_sala":
            # filho andando (meio do ciclo) e gato no sofa
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.70, 3.10, 0.15), B(3.2, 1.2, 0.55))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(2.45, 1.55),
                Vector2(3.55, 1.55))
            _filho.congelar_animacao(1.0, 0.62)
            _gato.posicionar(Vector2(1.36, 1.50), 0.56,
                Vector2(2.6, 1.55))
        "gato_bancada":
            # gato sentado na bancada da cozinha, filho na cozinha
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.75, 3.6, 0.15), B(2.6, 5.6, 1.0))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.35, 4.82),
                Vector2(1.55, 5.60))
            _filho.congelar_animacao(0.0, 0.0)
            _gato.posicionar(Vector2(1.55, 5.60), 0.98,
                Vector2(0.75, 3.6))
        "gato_sentado", "gato_pulando", "gato_deitado":
            # gato do Lukas rigado, de frente na sala
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(1.35, 2.65, 0.15), B(2.50, 2.65, 0.20))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(1.15, 1.55))
            _filho.congelar_animacao(0.0, 0.0)
            if vista == "gato_sentado":
                _gato.posicionar(Vector2(2.50, 2.65), 0.0,
                    Vector2(1.35, 2.65), &"sentar", 1.0)
            elif vista == "gato_pulando":
                _gato.posicionar(Vector2(2.50, 2.65), 0.35,
                    Vector2(3.55, 2.65), &"pular", 0.42)
            else:
                _gato.posicionar(Vector2(2.50, 2.65), 0.0,
                    Vector2(1.35, 2.65), &"deitar", 1.0)
        "mae_sentada":
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.75, 1.48, 0.15), B(1.1, 1.48, 0.75))
            _sentar("sofa")
            _jogador.congelar_acao(&"sentar", 4.0)
            # camera de frente p/ ela (olhar p/ oeste, modelo p/ leste)
            _jogador._yaw += PI
            _jogador.rotation.y = _jogador._yaw
            _jogador.modelo.rotation.y = 0.0
            _jogador.pivo.rotation.x = -0.22
        "mae_preparando":
            # Ajuste 4: gesto de beber o cafe pronto do copo
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _rotina.preparar_foto("ajuste4_bebendo")
            _jogador.ir_para(B(PREPARAR_POS.x, PREPARAR_POS.y,
                0.0), B(PREPARAR_POS.x + 2.0, PREPARAR_POS.y,
                0.95))
            _jogador.congelar_acao(&"preparar_bebida", 6.0)
        "ajuste4_trio", "ajuste4_micro", "ajuste4_pronto", \
        "ajuste4_bebendo":
            # Ajuste 4: trio na bancada norte / copo no
            # micro / pronto com vapor / bebendo com prompt
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
            _gato.global_position = B(2.25, 3.05, 0.0)
            _rotina.preparar_foto(vista)
            if vista == "ajuste4_trio":
                _jogador.ir_para(B(3.02, 4.60, 0.15),
                    B(3.10, 5.66, 1.08))
            elif vista in ["ajuste4_micro", "ajuste4_pronto"]:
                _cozinha.alternar(
                    "microondas:Pivo_Porta_Microondas", true)
                _jogador.ir_para(B(3.45, 4.92, 0.15),
                    B(4.11, 4.98, 1.05))
            else:
                _jogador.ir_para(B(3.14, 4.65, 0.15),
                    B(3.14, 5.50, 0.99))
            _aviso_ate = 0.0
        "ajuste5_pia_copo", "ajuste5_pia_sem_copo", \
        "ajuste5_banheiro":
            # Ajuste 5: pia da cozinha com/sem copo (prompt
            # T de beber ou ensinando) e pia do banheiro com
            # copo na mao sem prompt de beber
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
            _gato.global_position = B(2.25, 3.05, 0.0)
            if _logica:
                # foto nao roda iniciar_campanha: preenche
                # TODAS as necessidades (mae/filho/gato
                # nascem {} e o _process da logica acessa
                # mae["energia"] etc. -- era o SCRIPT ERROR
                # das vistas ajuste5_*). Valores calmos p/
                # so o prompt da pia aparecer; sede 30 e o
                # ponto da foto (T de beber com copo).
                _logica.mae = {"energia": 70.0, "fome": 60.0,
                    "sede": 30.0, "higiene": 70.0,
                    "banheiro": 30.0, "beleza": 55.0,
                    "estresse": 10.0}
                _logica.filho_nec = {"fome": 10.0,
                    "sede": 10.0, "atencao": 10.0,
                    "tedio": 10.0, "sono": 10.0,
                    "higiene": 10.0, "banheiro": 10.0}
                _logica.gato_nec = {"comida": 100.0,
                    "agua": 100.0, "caixa": 0.0}
                _logica.ativo = true
                _logica.estado = "dia"
                _logica.hora_min = 600.0
                _logica._evento_timer = 9999.0
                _logica._respiro_t = 9999.0
                _logica.expectativas = []
                _logica.dividas = []
                _logica._canal.clear()
                _logica._telefone.clear()
                _logica._escolha.clear()
                _logica._lavar_pratos()
            _rotina.preparar_foto(vista)
            if vista == "ajuste5_banheiro":
                # dentro do banheiro, porta fechada fora do
                # quadro; longe da cesta p/ nao pintar prompt
                # dela (o ponto e: nenhum prompt de beber)
                _jogador.ir_para(B(5.60, 0.85, 0.15),
                    B(6.10, 0.30, 1.05))
            else:
                _jogador.ir_para(B(1.75, 4.70, 0.15),
                    B(1.75, 5.55, 0.85))
            _aviso_ate = 0.0
        "mae_deitada", "mae_levantando":
            # deitada na cama do quarto principal, cobertor por
            # cima e rosto exausta; levantando congela a transicao
            _alternar_porta("quarto_principal")
            _jogador.definir_visao(true, true)
            _deitar()
            if vista == "mae_deitada":
                _jogador.congelar_acao(&"deitar", 1.0)
            else:
                _jogador.congelar_acao(&"levantar_transicao", 1.15)
            _jogador.set_expressao(&"exausta")
            _jogador.get_node("Expressao").definir_piscar_ativo(false)
            if _cobertor:
                _cobertor.visible = true
                _cobertor.position = Vector3.ZERO
        "fase_a_geladeira":
            # A1: geladeira e freezer abertos, cheios de comida
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _cozinha.alternar("geladeira:Pivo_Porta_Geladeira", true)
            _cozinha.alternar("geladeira:Pivo_Porta_Freezer", true)
            _jogador.ir_para(B(2.55, 4.85, 0.15), B(4.04, 4.05, 1.0))
        "fase_a_armarios":
            # A2: armarios baixo/alto abertos com o conteudo guardado
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            for id in ["armario_baixo:Pivo_Porta_Esquerda",
                    "armario_baixo:Pivo_Porta_Direita",
                    "armario_alto:Pivo_Porta_Esquerda",
                    "armario_alto:Pivo_Porta_Direita",
                    "gaveteiro:Pivo_Gaveta_1"]:
                _cozinha.alternar(id, true)
            _jogador.ir_para(B(3.30, 3.95, 0.15), B(3.30, 5.60, 1.18))
        "ajuste2_fechado", "ajuste2_esquerda_aberta", \
        "ajuste2_direita_aberta", "ajuste2_meio_arco", \
        "ajuste2_panela_vao":
            # Ajuste 2: porta do armario baixo (folha direita
            # estreita + enchimento de canto, teto de 90)
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
            _gato.global_position = B(2.25, 3.05, 0.0)
            if vista in ["ajuste2_esquerda_aberta",
                    "ajuste2_panela_vao"]:
                _cozinha.alternar(
                    "armario_baixo:Pivo_Porta_Esquerda", true)
            if vista in ["ajuste2_direita_aberta",
                    "ajuste2_meio_arco"]:
                _cozinha.alternar(
                    "armario_baixo:Pivo_Porta_Direita", true)
            if vista == "ajuste2_meio_arco":
                var pivo_dir: Node3D = _cozinha._articulados[
                    "armario_baixo:Pivo_Porta_Direita"]["pivo"]
                pivo_dir.rotation.y -= deg_to_rad(45.0)
            if vista == "ajuste2_panela_vao":
                _jogador.ir_para(B(2.95, 4.25, 0.15),
                    B(2.95, 5.59, 0.56))
            elif vista in ["ajuste2_direita_aberta",
                    "ajuste2_meio_arco"]:
                _jogador.ir_para(B(2.45, 3.95, 0.15),
                    B(3.45, 5.45, 0.50))
            else:
                _jogador.ir_para(B(3.05, 3.90, 0.15),
                    B(3.30, 5.55, 0.55))
            _aviso_ate = 0.0
        "ajuste3_bancada", "ajuste3_armario_aberto":
            # Ajuste 3: bancada norte/leste sem panela solta
            # (canto 3,82/5,58 livre p/ cafe e pouso do gato);
            # armario baixo aberto com a unica panela
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _filho.ir_para_ponto(Vector2(3.40, 2.80),
                Vector2(2.30, 2.85))
            _gato.global_position = B(2.25, 3.05, 0.0)
            if vista == "ajuste3_armario_aberto":
                _cozinha.alternar(
                    "armario_baixo:Pivo_Porta_Esquerda", true)
                _jogador.ir_para(B(2.70, 3.90, 0.15),
                    B(3.30, 5.55, 0.62))
            else:
                _jogador.ir_para(B(2.45, 4.05, 0.15),
                    B(3.80, 5.55, 0.95))
            _aviso_ate = 0.0
        "fase_a_gato":
            # A3: pote de racao e tigelas, gato sentado ao lado
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(5.08, 1.95, 0.15), B(4.80, 0.55, 0.20))
            _gato.posicionar(Vector2(5.14, 0.72), 0.0,
                Vector2(4.80, 0.72), &"sentar", 1.0)
        "fase_a_estados":
            # A4: 4 estados da comida lado a lado na mesa
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _fase_a.preparar_foto_estados()
            _jogador.ir_para(B(2.10, 3.30, 0.15), B(2.10, 4.15, 0.72))
        "fase_a_pc_cartoes":
            # A5: cartoes de demanda e grupos na tela do PC ligado
            _alternar_porta("quarto_2")
            _jogador.definir_visao(false, true)
            _casa._definir_ligado("escritorio_pc", true)
            _fase_a._process(0.0)
            _jogador.ir_para(B(8.65, 1.30, 0.15), B(8.65, 0.42, 1.02))
        "fase_a_balao_celular":
            # A6+A7: balao sobre o filho e celular no HUD
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(1.90, 1.55, 0.15), B(3.55, 1.55, 0.88))
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(2.35, 1.55))
            _filho.congelar_animacao(0.0, 0.0)
            _fase_a.mostrar_fala(_filho, "Bom dia, mãe!", 30.0, 1.45)
            _fase_a.definir_celular_visivel(true)
        "fase_d_celular", "fase_d_filho", "fase_d_trabalho", \
                "fase_d_leitura", "onda2_pesadelo":
            # D1-D8: celular vivo, demanda, trabalho, leitura
            _alternar_porta("entrada")
            if _logica:
                _logica.preparar_foto(vista)
        "fase_c_bancada", "fase_c_fogao", "fase_c_mesa_gato", \
                "fase_c_comendo":
            # C1-C9: momentos-chave da rotina de cozinhar
            _alternar_porta("entrada")
            _rotina.preparar_foto(vista)
            _jogador.definir_visao(false, true)
            if vista == "fase_c_bancada":
                _jogador.ir_para(B(2.15, 4.35, 0.10),
                    B(3.15, 5.60, 0.95))
            elif vista == "fase_c_fogao":
                _jogador.ir_para(B(0.45, 4.30, 0.10),
                    B(1.35, 5.55, 0.85))
            elif vista == "fase_c_mesa_gato":
                _jogador.ir_para(B(0.30, 3.30, 0.10),
                    B(2.30, 4.85, 0.55))
                _gato.posicionar(Vector2(5.14, 0.72), 0.0,
                    Vector2(4.80, 0.72), &"sentar", 1.0)
            else:
                # mae e filho sentados comendo nos lugares
                _jogador.definir_visao(true, true)
                _jogador.ir_para(B(1.72, 3.43, 0.0),
                    B(2.10, 4.15, 0.75))
                _sentar("cadeira_jantar_1")
                _filho.global_position = \
                    Vector3(2.48, 0.0, -3.43)
                _filho.definir_ativo(true)
                _filho.sentar_em("cadeira_jantar_2", 60.0)
                _gato.posicionar(Vector2(5.14, 0.72), 0.0,
                    Vector2(4.80, 0.72), &"sentar", 1.0)
        "cozinha_interativa":
            _alternar_porta("entrada")
            _cozinha.preparar_foto()
            _jogador.ir_para(B(0.80, 3.65, 0.15), B(2.95, 5.60, 0.72))
        "pia_pratos":
            _alternar_porta("entrada")
            _cozinha.preparar_foto()
            _jogador.ir_para(B(1.75, 4.92, 0.15), B(1.75, 5.58, 0.74))
        "cozinha_montada":
            _alternar_porta("entrada")
            _colocar_no_layout_original("geladeira")
            _colocar_em("microondas", Vector2(4.10, 4.90), -PI / 2.0)
            _colocar_no_layout_original("banqueta_1")
            _colocar_no_layout_original("banqueta_2")
            _colocar_no_layout_original("banqueta_3")
            _jogador.ir_para(B(0.75, 3.2, 0.15), B(3.9, 5.1, 1.0))
        "mae_pegar_objetos", "mae_nao_filho", "mae_conversa", \
        "mae_telefone", "mae_bocejo", "mae_cansada_andando", \
        "mae_incentivo_filho":
            # acoes do polimento congeladas no meio do gesto
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.3, 2.95, 0.15), B(2.5, 5.2, 1.15))
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            match vista:
                "mae_pegar_objetos":
                    _jogador.congelar_acao(&"pegar_objetos", 1.45)
                "mae_nao_filho", "mae_incentivo_filho":
                    # K21/K22: 1a pessoa dela na frente dele;
                    # o que le e a REACAO dele (manhoso x
                    # aliviado+gesto). Rosto dela: mae_rosto_*
                    var incentivo := vista == "mae_incentivo_filho"
                    _jogador.definir_visao(false, true)
                    _jogador.ir_para(Vector3(2.30, 0.05, -2.35),
                        Vector3(3.55, 0.72, -2.35))
                    _jogador.set_expressao(&"incentivo"
                        if incentivo else &"brava_contida")
                    _jogador.congelar_acao(&"concordar"
                        if incentivo else &"nao_filho", 0.9)
                    _filho.ir_para_ponto(Vector2(3.55, 2.35),
                        Vector2(2.30, 2.35))
                    _filho.get_node("Expressao") \
                        .definir_piscar_ativo(false)
                    _filho.set_expressao(&"aliviado"
                        if incentivo else &"manhoso")
                    _filho.congelar_acao(&"gesto_feliz"
                        if incentivo else &"conversa", 0.8)
                    _filho.definir_ativo(false)
                "mae_conversa":
                    _jogador.congelar_acao(&"conversa", 3.0)
                "mae_telefone":
                    _jogador.congelar_acao(&"falar_telefone", 3.0)
                "mae_bocejo":
                    _jogador.set_exaustao(0.85)
                    _jogador.congelar_acao(&"bocejo", 2.8)
                "mae_cansada_andando":
                    _jogador.set_exaustao(0.85)
                    _jogador.congelar_animacao(1.0, 0.15)
        "mae_segurando_uma", "mae_segurando_duas", \
        "mae_segurando_andando", "mae_alcancando_alto", \
        "mae_segurando_colo", "mae_segurando_colo_lateral":
            # item 2 de frente p/ camera (3a pessoa atras dela
            # esconderia os bracos): modelo virado p/ camera.
            # A lateral do colo gira o mesmo tableau 90 graus:
            # de perfil, o apoio das maos embaixo dele aparece
            # (a frontal esconde atras do corpo do filho)
            _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(2.35, 2.35, 0.0), B(2.35, 5.0, 0.8))
            _jogador.modelo.rotation.y = 0.0
            if not vista.begins_with("mae_segurando_colo"):
                _filho.ir_para_ponto(Vector2(3.9, 0.6),
                    Vector2(2.35, 2.35))
                _filho.definir_ativo(false)
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            match vista:
                "mae_segurando_uma":
                    _jogador.congelar_pose_bracos(
                        &"segurar_uma_mao")
                    _jogador.congelar_animacao(0.0, 0.0)
                    _jogador._pose_bracos.aplicar(0.016)
                    _encenar_prop_foto(_jogador.modelo,
                        _jogador.pose_bracos_estado()[
                            "mao_direita"]
                            + Vector3(0.02, 0.055, 0.035),
                        "copo")
                "mae_segurando_duas":
                    _jogador.congelar_pose_bracos(
                        &"segurar_duas_maos")
                    _jogador.congelar_animacao(0.0, 0.0)
                    _jogador._pose_bracos.aplicar(0.016)
                    var est_duas: Dictionary = \
                        _jogador.pose_bracos_estado()
                    _encenar_prop_foto(_jogador.modelo,
                        (est_duas["mao_direita"]
                            + est_duas["mao_esquerda"]) * 0.5
                            + Vector3(0.0, 0.055, 0.02),
                        "panela")
                "mae_segurando_andando":
                    _jogador.congelar_pose_bracos(
                        &"segurar_duas_maos")
                    _jogador.congelar_animacao(1.0, 0.45)
                    _jogador._pose_bracos.aplicar(0.016)
                    var est_andando: Dictionary = \
                        _jogador.pose_bracos_estado()
                    _encenar_prop_foto(_jogador.modelo,
                        (est_andando["mao_direita"]
                            + est_andando["mao_esquerda"]) * 0.5
                            + Vector3(0.0, 0.055, 0.02),
                        "panela")
                "mae_alcancando_alto":
                    _jogador.congelar_pose_bracos(
                        &"alcancar_alto")
                    _jogador.congelar_animacao(0.0, 0.0)
                "mae_segurando_colo", \
                "mae_segurando_colo_lateral":
                    var lateral := \
                        vista == "mae_segurando_colo_lateral"
                    if lateral:
                        # perfil p/ direita da tela, braco
                        # direito (o de apoio) p/ camera
                        _jogador.modelo.rotation.y = PI / 2.0
                    _jogador.congelar_pose_bracos(
                        &"segurar_colo")
                    _jogador.congelar_animacao(0.0, 0.0)
                    _jogador._pose_bracos.aplicar(0.016)
                    # esperando = sem gravidade/clamp: fica
                    # suspenso no colo como a logica o poe --
                    # mesmas constantes e orientacao do colo
                    # real (de frente p/ ela; antes a foto o
                    # punha olhando p/ fora, 0,42/+0,62, e
                    # provava uma pose que o jogo nao tem)
                    _filho.esperar_no_lugar()
                    var colo_d: float = \
                        _jogador._pose_bracos.COLO_DISTANCIA
                    var colo_h: float = \
                        _jogador._pose_bracos.COLO_ALTURA
                    _filho.global_position = \
                        _jogador.global_position \
                        + (Vector3(colo_d, colo_h, 0.0)
                            if lateral
                            else Vector3(0.0, colo_h, colo_d))
                    _filho.rotation.y = PI / 2.0 if lateral \
                        else 0.0
                    (_filho.get_node("Colisao")
                        as CollisionShape3D).disabled = true
                    _filho.set_expressao(&"feliz")
                    _filho.congelar_pose_bracos(&"colo")
                    _filho.congelar_animacao(0.0, 0.0)
                    _filho._pose_bracos.aplicar(0.016)
                    _filho.definir_ativo(false)
        "filho_segurando", "filho_pedindo_colo", \
        "filho_alcancando":
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.35, 1.55, 0.15), B(3.55, 1.55, 0.62))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(2.35, 1.55))
            _filho.get_node("Expressao") \
                .definir_piscar_ativo(false)
            match vista:
                "filho_segurando":
                    _filho.congelar_pose_bracos(
                        &"segurar_duas_maos")
                    _filho.congelar_animacao(1.0, 0.4)
                    _filho._pose_bracos.aplicar(0.016)
                    var est_filho: Dictionary = \
                        _filho.pose_bracos_estado()
                    _encenar_prop_foto(_filho.modelo,
                        (est_filho["mao_direita"]
                            + est_filho["mao_esquerda"]) * 0.5
                            + Vector3(0.0, 0.045, 0.02),
                        "bola")
                "filho_pedindo_colo":
                    _filho.set_expressao(&"manhoso")
                    _filho.congelar_pose_bracos(&"pedir_colo")
                    _filho.congelar_animacao(0.0, 0.0)
                "filho_alcancando":
                    _filho.congelar_pose_bracos(
                        &"alcancar_alto")
                    _filho.congelar_animacao(0.0, 0.0)
            _filho.definir_ativo(false)
        "mae_pensando_roupa":
            _alternar_porta("quarto_principal")
            _casa.preparar_foto("quarto")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(8.15, 4.60, 0.15), B(9.65, 4.60, 1.05))
            _jogador.congelar_acao(&"pensando", 1.8)
        "filho_conversa":
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.35, 1.55, 0.15), B(3.55, 1.55, 0.62))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(3.55, 1.55),
                Vector2(2.35, 1.55))
            _filho.congelar_acao(&"conversa", 3.0)
        "npc_conversa":
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(1.45, 1.55, 0.15), B(3.55, 1.55, 0.95))
            _jogador.congelar_animacao(0.0, 0.0)
            _filho.ir_para_ponto(Vector2(4.30, 2.80),
                Vector2(1.45, 1.55))
            _filho.congelar_animacao(0.0, 0.0)
            var cena_npc: PackedScene = load(
                "res://assets/npcs/policial_f.glb")
            if cena_npc:
                var npc: Node3D = cena_npc.instantiate()
                npc.position = B(3.55, 1.55, 0.0)
                npc.rotation.y = -PI / 2.0  # frente +Z p/ oeste
                add_child(npc)
                Conversa.tocar(npc)
                var tocador_npc := Conversa._tocador(npc)
                if tocador_npc:
                    tocador_npc.seek(3.0, true)
                    tocador_npc.speed_scale = 0.0
        "visita_porta", "visita_conversa_porta", "visita_sentada":
            _preparar_vista_visita(vista)
        "mesa_vazia":
            # prova 2026-12-27: mesa de jantar sem utensilio posto
            _montar_layout_video()
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.75, 3.30, 0.15),
                B(2.10, 4.15, 0.72))
            _filho.ir_para_ponto(Vector2(3.90, 2.80),
                Vector2(2.10, 4.15))
        "visita_contorna_sofa":
            # prova 2026-12-27: visita contornando a ponta norte
            # do sofa a caminho do assento (antes cruzava ele);
            # corpo nasce na portaria (I6) -- posicionamento
            # depois do spawn, no fluxo da foto abaixo
            _montar_layout_video()
            _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(3.30, 3.60, 0.15),
                B(1.15, 2.20, 0.55))
            _filho.ir_para_ponto(Vector2(4.00, 4.60),
                Vector2(1.15, 2.20))
            if not _visita.ativo():
                _visita.tocar_campainha("visita_f1")
        "fase_i_exterior_08h", "fase_i_exterior_17h", \
        "fase_i_exterior_21h", "fase_i_janela_08h", \
        "fase_i_janela_17h", "fase_i_janela_21h", \
        "fase_i_porta_08h", "fase_i_porta_17h", \
        "fase_i_porta_21h", "fase_i_area_comum", \
        "fase_i_abertura", "fase_i_fim_dia":
            _preparar_vista_fase_i(vista)
        "fase_j_roupa_filho", "fase_j_roupa_azul", \
        "fase_j_roupa_xadrez", "fase_j_roupa_listrado", \
        "fase_j_roupa_bolinhas", "fase_j_roupa_roxo", \
        "fase_j_espelho", "fase_j_espelho_quarto", \
        "t21_banheiro_filho_eixo", \
        "t21_banheiro_dois_rotina", \
        "t21_quarto_filho_eixo", "t21_quarto_dois_3a", \
        "fase_j_taxi_rua", \
        "fase_j_mercado_fachada", "fase_j_mercado_interior", \
        "fase_j_mercado_compra", "fase_j_mercado_caixa":
            if _pedidos:
                _pedidos.preparar_vista(vista)
        "pc_menu":
            _alternar_porta("quarto_2")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(8.65, 1.55, 0.15),
                B(8.65, 0.42, 1.0))
            _casa.alternar("escritorio_pc")
        "fase_h_noite", "fase_h_pausa", "fase_h_chuveiro":
            # H3/H4/H5: glow da lampada a noite, pausa na
            # paleta, respingo do chuveiro
            _alternar_porta("entrada")
            if vista == "fase_h_chuveiro":
                _alternar_porta("banheiro")
                _casa.alternar("banheiro_porta_box", true)
                _casa.alternar("banheiro_chuveiro", true)
                _jogador.ir_para(B(6.95, 2.82, -0.05),
                    B(6.20, 2.75, 1.05))
            else:
                _jogador.ir_para(B(0.7, 3.1, 0.15), B(3.9, 0.2, 0.9))
                if vista == "fase_h_noite":
                    _direcao_luz.aplicar_hora(21.5)
                else:
                    _alternar_pausa()
            if _ajuda:
                _ajuda.visible = false
        "fase_f_sala_07h", "fase_f_sala_12h", "fase_f_sala_17h", \
        "fase_f_sala_21h", "fase_f_overlay", \
        "fase_f_qualidade_baixa", "fase_f_pausa_qualidade":
            # F1/F4/F5: mesma sala, horas/qualidade/overlay mudando
            _alternar_porta("entrada")
            _jogador.ir_para(B(0.7, 3.1, 0.15), B(3.9, 0.2, 0.9))
            if _ajuda:
                _ajuda.visible = false
            match vista:
                "fase_f_sala_07h":
                    _direcao_luz.aplicar_hora(7.0)
                "fase_f_sala_12h":
                    _direcao_luz.aplicar_hora(12.5)
                "fase_f_sala_17h":
                    _direcao_luz.aplicar_hora(17.5)
                "fase_f_sala_21h":
                    _direcao_luz.aplicar_hora(21.5)
                "fase_f_overlay":
                    _overlay.definir_visivel(true)
                "fase_f_qualidade_baixa":
                    QualidadeVisual.aplicar_nivel(2, get_viewport())
                    _ao_mudar_qualidade(2)
                "fase_f_pausa_qualidade":
                    _alternar_pausa()
        "mae_no_vaso":
            # sequencia real do vaso, segurada sentada p/ a foto
            _alternar_porta("banheiro")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(7.02, 1.30, 0.0),
                B(7.02, 0.54, 0.46))
            _casa.alternar("banheiro_tampa_vaso")
            _casa.segurar_vaso(30.0)
        "banheiro_interativo", "chuveiro_ligado", "guarda_roupa", \
        "escritorio", "sala_interativa", "mae_sentada_lado", \
        "mae_cadeira_lado", "mae_filho_cama", \
        "mae_roupa_xadrez", "mae_roupa_listrado", \
        "mae_roupa_floral":
            _preparar_vista_refino(vista)
    if vista == "mae_no_vaso":
        var t_vaso := 0.0
        while _casa.fase_vaso() != "sentada" and t_vaso < 10.0:
            await get_tree().create_timer(0.1).timeout
            t_vaso += 0.1
        # camera ao norte olhando p/ sul: ela de frente no vaso
        _jogador.definir_visao(true, true)
        _jogador._yaw = PI
        _jogador.rotation.y = PI
        _jogador.modelo.rotation.y = 0.0
        _jogador._pitch = -0.32
        _jogador.pivo.rotation.x = -0.32
        _jogador.braco.spring_length = 1.55
        for hud in [_ajuda, _legenda, _titulo, _prompt]:
            if hud:
                hud.visible = false
        await get_tree().physics_frame
        await get_tree().physics_frame
    if vista in ["visita_porta", "visita_conversa_porta"]:
        var espera_visita := 0.0
        while espera_visita < 20.0 and not (
                _visita.chegou_porta()
                or _visita.estado() == "conversa_porta"):
            await get_tree().create_timer(0.1).timeout
            espera_visita += 0.1
        if vista == "visita_conversa_porta":
            await _esperar_visita("conversa_porta", 10.0)
            _visita.segurar(30.0)
        await get_tree().physics_frame
        await get_tree().physics_frame
    if vista == "visita_contorna_sofa":
        var espera_npc := 0.0
        while _visita.npc_no() == null and espera_npc < 15.0:
            await get_tree().create_timer(0.1).timeout
            espera_npc += 0.1
        if _visita.npc_no():
            _visita.escala_tempo = 0.35
            _visita.npc_no().global_position = B(0.42, 2.87, 0.0)
            _visita._no_atual = "ronda_4"
            _visita._ir_para([Vector2(1.86, 1.48)], "sentar")
    if vista == "visita_sentada":
        # fluxo real da campainha ate sentar (acelerado na vista)
        await _esperar_visita("sentado", 25.0)
        _visita.segurar(30.0)  # segura sentada p/ a foto
        _jogador.definir_visao(false, true)
        _jogador.ir_para(B(3.15, 1.48, 0.15), B(1.24, 1.48, 0.5))
        if _ajuda:
            _ajuda.visible = false
        if _legenda:
            _legenda.visible = false
        if _titulo:
            _titulo.visible = false
        await get_tree().physics_frame
        await get_tree().physics_frame
    if vista == "fase_c_comendo":
        # Correcao C6: foto so com o filho sentado de verdade
        # (transicao de sentar leva ~2,3s; 1,2s nao bastava)
        var espera := 0.0
        while espera < 20.0 and not (
                _filho.sentado_em == "cadeira_jantar_2"
                and _filho.fase_sentar() == "sentado"):
            await get_tree().create_timer(0.25).timeout
            espera += 0.25
        print("APTO_FOTO_COMENDO filho_sentado=",
            _filho.sentado_em, " fase=", _filho.fase_sentar(),
            " mae_sentada=", _sentado_em)
        # a espera do filho da tempo da mae terminar: volta
        # os pratos p/ servidos no meio da refeicao p/ a foto
        for prato_id in ["prato_mae", "prato_filho"]:
            var prato_foto: Dictionary = _rotina.item(prato_id)
            prato_foto["estado"] = "pronta"
            prato_foto["progresso"] = 0.15
            _rotina._atualizar_conteudo_prato(prato_id)
        _aviso_ate = 0.0
        _atualizar_prompt()
    await get_tree().create_timer(1.2).timeout
    if vista in ["fase_i_abertura", "fase_i_fim_dia"]:
        # foto no meio da cena: letterbox + balao pausando
        # (balao da abertura em 3,6 s, do fim em 4,7 s;
        # espera o typewriter completar)
        await get_tree().create_timer(
            3.4 if vista == "fase_i_abertura" else 4.6).timeout
    # a validacao assincrona pode ter restaurado a primeira pessoa
    # depois do match acima; reaplica a visao da foto antes de capturar
    if vista.begins_with("mae_terceira") or vista in [
            "mae_idle_terceira", "mae_andando_terceira",
            "mae_correndo_terceira", "mae_idle_visita",
            "mae_e_filho_sala", "quarto_passagem", "mae_sentada",
            "mae_preparando", "mae_deitada", "mae_levantando",
            "mae_pegar_objetos", "mae_conversa",
            "fase_c_comendo",
            "mae_telefone", "mae_bocejo", "mae_cansada_andando",
            "mae_segurando_uma", "mae_segurando_duas",
            "mae_segurando_andando", "mae_alcancando_alto",
            "mae_segurando_colo", "mae_segurando_colo_lateral",
            "mae_pensando_roupa"] \
            or vista.begins_with("mae_rosto_"):
        _jogador.definir_visao(true, true)
        if vista in ["mae_pegar_objetos", "mae_nao_filho",
                "mae_conversa", "mae_telefone", "mae_bocejo",
                "mae_cansada_andando", "mae_pensando_roupa",
                "mae_segurando_uma", "mae_segurando_duas",
                "mae_segurando_andando", "mae_alcancando_alto",
                "mae_segurando_colo",
                "mae_segurando_colo_lateral",
                "mae_incentivo_filho"]:
            for hud in [_ajuda, _legenda, _titulo, _prompt]:
                if hud:
                    hud.visible = false
        if vista in ["mae_segurando_uma", "mae_segurando_duas",
                "mae_segurando_andando", "mae_alcancando_alto",
                "mae_segurando_colo",
                "mae_segurando_colo_lateral"]:
            # enquadramento de prova: corpo inteiro, sem HUD
            # tampando os bracos na cintura; a lateral mantem
            # o perfil (nao volta p/ frente)
            _jogador.braco.spring_length = 2.5
            _jogador.modelo.rotation.y = PI / 2.0 \
                if vista == "mae_segurando_colo_lateral" \
                else 0.0
            _jogador._pitch = -0.10
            _jogador.pivo.rotation.x = -0.10
            if _hud_nova:
                _hud_nova.visible = false
        if vista.begins_with("mae_rosto_"):
            # camera perto e modelo de frente para ela (foto do rosto)
            _jogador.braco.spring_length = 1.05
            _jogador.modelo.rotation.y = 0.0
            _jogador.get_node("Expressao").definir_piscar_ativo(false)
            _jogador.set_expressao(StringName(
                vista.trim_prefix("mae_rosto_")))
        await get_tree().physics_frame
        await get_tree().physics_frame
        await get_tree().physics_frame
        if vista.begins_with("mae_rosto_"):
            _jogador.braco.spring_length = 1.05
            _jogador.modelo.rotation.y = 0.0
            _jogador.pivo.rotation.x = 0.25
            if _ajuda:
                _ajuda.visible = false
            if _legenda:
                _legenda.visible = false
            if _titulo:
                _titulo.visible = false
            if _prompt:
                _prompt.visible = false
    elif vista.begins_with("mae_primeira") \
            or vista in ["casa_mobiliada", "filho_quarto",
            "filho_sentado", "filho_pulando", "filho_bravo",
            "filho_segurando", "filho_pedindo_colo",
            "filho_alcancando",
            "filho_conversa", "npc_conversa"] \
            or vista.begins_with("filho_rosto_"):
        _jogador.definir_visao(false, true)
        if vista in ["filho_segurando", "filho_pedindo_colo",
                "filho_alcancando"]:
            for hud in [_ajuda, _legenda, _titulo, _prompt]:
                if hud:
                    hud.visible = false
            if _hud_nova:
                _hud_nova.visible = false
        if vista.begins_with("filho_rosto_"):
            _filho.get_node("Expressao").definir_piscar_ativo(false)
            _filho.set_expressao(StringName(
                vista.trim_prefix("filho_rosto_")))
            if _ajuda:
                _ajuda.visible = false
            if _legenda:
                _legenda.visible = false
            if _titulo:
                _titulo.visible = false
            if _prompt:
                _prompt.visible = false
    if vista == "filho_sentado":
        # a validacao assincrona mexe no filho durante a espera;
        # reaplica a pose sentada no sofa antes de capturar
        _jogador.definir_visao(false, true)
        _jogador.ir_para(B(3.15, 1.48, 0.15), B(1.24, 1.48, 0.45))
        _filho.ir_para_ponto(Vector2(1.24, 1.48),
            Vector2(3.15, 1.48))
        _filho.global_position.y = 0.505 - 0.245
        _filho.sentado_em = "sofa"
        _filho.set_expressao(&"feliz")
        _filho.congelar_acao(&"sentar_cadeira", 3.5)
        if _ajuda:
            _ajuda.visible = false
        if _legenda:
            _legenda.visible = false
        if _titulo:
            _titulo.visible = false
        await get_tree().physics_frame
        await get_tree().physics_frame
    if vista in ["mae_deitada", "mae_levantando"]:
        _jogador.definir_visao(true, true)
        _posicionar_deitada()
        _deitada_em = "cama_casal"
        if vista == "mae_deitada":
            _jogador.congelar_acao(&"deitar", 1.0)
        else:
            _jogador.congelar_acao(&"levantar_transicao", 1.15)
        _jogador.set_expressao(&"exausta")
        _jogador.get_node("Expressao").definir_piscar_ativo(false)
        if _cobertor:
            _cobertor.visible = true
            _cobertor.position = Vector3.ZERO
        if _ajuda:
            _ajuda.visible = false
        if _legenda:
            _legenda.visible = false
        if _titulo:
            _titulo.visible = false
        if _prompt:
            _prompt.visible = false
        await get_tree().physics_frame
        await get_tree().physics_frame
    if vista.begins_with("ajuste4_") \
            or vista.begins_with("ajuste5_"):
        _aviso_ate = 0.0
        _atualizar_mira()
        if _logica and _logica.ativo:
            _logica._atualizar_prompt_logica()
    if vista.begins_with("fase_a_") or vista.begins_with("ajuste3_") or vista in ["cozinha_interativa", "pia_pratos", "mesa_vazia", "visita_contorna_sofa"]:
        if _ajuda:
            _ajuda.visible = false
        if _legenda:
            _legenda.visible = false
        if _titulo:
            _titulo.visible = false
        if _prompt:
            _prompt.visible = false
    if vista in ["banheiro_interativo", "chuveiro_ligado",
            "guarda_roupa", "escritorio", "sala_interativa",
            "mae_sentada_lado", "mae_cadeira_lado",
            "mae_filho_cama", "mae_roupa_xadrez",
            "mae_roupa_listrado", "mae_roupa_floral"]:
        _preparar_vista_refino(vista)
        await get_tree().physics_frame
        await get_tree().physics_frame
        if _prompt:
            _prompt.visible = false
        if _ajuda:
            _ajuda.visible = false
    if vista.begins_with("fase_j_") \
            or vista.begins_with("t21_"):
        for hud in [_ajuda, _legenda, _titulo, _prompt]:
            if hud:
                hud.visible = false
        await get_tree().physics_frame
        await get_tree().physics_frame
        await get_tree().process_frame
        await get_tree().process_frame
        if _pedidos:
            # T2.1: separar "copia desligada" de "ligada mas
            # ilegivel" no log da foto
            print("T21_ESPELHO_ATIVO vista=", vista,
                " banheiro_mae=",
                _pedidos.espelho_ativo_em("banheiro", "mae"),
                " banheiro_filho=",
                _pedidos.espelho_ativo_em(
                    "banheiro", "filho"),
                " quarto_mae=",
                _pedidos.espelho_ativo_em("quarto", "mae"),
                " quarto_filho=",
                _pedidos.espelho_ativo_em("quarto", "filho"))
    if vista == "fantasma":
        _seguir_fantasma()
    if vista.begins_with("k46_") \
            or vista.begins_with("k45_") \
            or vista.begins_with("braco_1a_") \
            or vista == "sala_tv_longe":
        # braco em 1a: espera pose/cabeca assentarem
        for i in 40:
            await get_tree().process_frame
        await get_tree().physics_frame
        await get_tree().physics_frame
        if _rotina.carregando() != "":
            _rotina.atualizar_fantasma()
        _atualizar_mira()
        print("APTO_VISTA ", vista, " mirada=", _mirada,
            " prompt=", _prompt.text,
            " braco_1a=",
            _jogador.bracos_primeira_pessoa_ativos(),
            " cabeca_escala=",
            snappedf(_jogador.cabeca_escala_atual(), 0.001))
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    # screenshot FORA do projeto (user://screenshots): nao suja
    # a pasta do jogo nem entra no zip (pedido do Lukas)
    DirAccess.make_dir_recursive_absolute(
        ProjectSettings.globalize_path("user://screenshots"))
    var caminho := ProjectSettings.globalize_path(
        "user://screenshots/screenshot_" + vista + ".png")
    print("APTO_SCREENSHOT ", caminho, " erro=", img.save_png(caminho),
        " tamanho=", img.get_size())
    get_tree().quit()


## ---------- pausa (Esc) e volta ao menu ----------
func _criar_pausa() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 6
    add_child(camada)
    _pausa = PanelContainer.new()
    _pausa.set_anchors_preset(Control.PRESET_CENTER)
    _pausa.position = Vector2(-210, -320)
    _pausa.size = Vector2(420, 640)
    _pausa.visible = false
    # HUD nova: painel de vidro do atlas (9-slice)
    if _hud_nova:
        _pausa.add_theme_stylebox_override("panel",
            _hud_nova._estilo("painel_vidro",
                Vector4(24, 24, 24, 24)))
    camada.add_child(_pausa)
    var caixa := VBoxContainer.new()
    caixa.alignment = BoxContainer.ALIGNMENT_CENTER
    caixa.add_theme_constant_override("separation", 8)
    _pausa.add_child(caixa)
    var titulo := Label.new()
    titulo.text = "MAINHA SIMULATOR"
    titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    titulo.add_theme_font_size_override("font_size", 26)
    titulo.add_theme_color_override("font_color", Color(0.36, 0.18, 0.14))
    caixa.add_child(titulo)
    # F4: qualidade tambem na pausa (mesmo botao do menu principal)
    var botao_qualidade: Button = QualidadeVisual.criar_botao(
        get_viewport())
    botao_qualidade.custom_minimum_size = Vector2(260, 48)
    botao_qualidade.add_theme_font_size_override("font_size", 22)
    botao_qualidade.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    var eq := StyleBoxFlat.new()
    eq.bg_color = Color(0.72, 0.90, 0.82)
    eq.border_color = Color(0.42, 0.23, 0.17)
    eq.set_border_width_all(3)
    eq.set_corner_radius_all(20)
    botao_qualidade.add_theme_stylebox_override("normal", eq)
    botao_qualidade.pressed.connect(func() -> void:
        Audio.efeito("select")
        # ressincroniza a instancia: manual->auto liga o automatico
        # na hora, auto->manual desliga, nivel nao dessincroniza
        if _qualidade:
            _qualidade.setup(true)
        _ao_mudar_qualidade(_nivel_qualidade_escolhido()))
    var centro_q := CenterContainer.new()
    centro_q.add_child(botao_qualidade)
    caixa.add_child(centro_q)
    for item in [["Continuar", "_fechar_pausa"],
            ["Menu principal", "_voltar_menu"], ["Sair", "_sair_jogo"]]:
        var b := Button.new()
        b.text = item[0]
        b.custom_minimum_size = Vector2(260, 48)
        b.add_theme_font_size_override("font_size", 24)
        b.add_theme_color_override("font_color", Color(0.36, 0.18, 0.14))
        var eb := StyleBoxFlat.new()
        eb.bg_color = Color(0.98, 0.80, 0.84)
        eb.border_color = Color(0.42, 0.23, 0.17)
        eb.set_border_width_all(3)
        eb.set_corner_radius_all(20)
        b.add_theme_stylebox_override("normal", eb)
        var eh := eb.duplicate() as StyleBoxFlat
        eh.bg_color = Color(0.72, 0.90, 0.82)
        b.add_theme_stylebox_override("hover", eh)
        b.pressed.connect(Callable(self, item[1]))
        b.mouse_entered.connect(
            func() -> void: Audio.efeito("select"))
        b.focus_entered.connect(
            func() -> void: Audio.efeito("select"))
        var centro := CenterContainer.new()
        centro.add_child(b)
        caixa.add_child(centro)
    # D1: save migra do celular p/ a pausa (7/8/9 livres do
    # conflito com o trabalho); save_campanha monta aqui
    _caixa_save_pausa = VBoxContainer.new()
    _caixa_save_pausa.add_theme_constant_override(
        "separation", 6)
    caixa.add_child(_caixa_save_pausa)
    var botao_ajuda := Button.new()
    botao_ajuda.text = "Ajuda — teclas e toque (H)"
    botao_ajuda.custom_minimum_size = Vector2(300, 48)
    botao_ajuda.add_theme_font_size_override("font_size", 20)
    botao_ajuda.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    botao_ajuda.focus_mode = Control.FOCUS_NONE
    botao_ajuda.pressed.connect(func() -> void:
        if _hud_nova:
            _hud_nova.definir_ajuda_visivel(
                not _hud_nova.ajuda_visivel()))
    var centro_ajuda := CenterContainer.new()
    centro_ajuda.add_child(botao_ajuda)
    caixa.add_child(centro_ajuda)
    # N09/N04: COMO JOGAR tambem na pausa (mesma tela do
    # menu/despertar, sem marcar visto)
    var botao_como := Button.new()
    botao_como.text = "Como jogar"
    botao_como.custom_minimum_size = Vector2(300, 48)
    botao_como.add_theme_font_size_override("font_size", 20)
    botao_como.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    botao_como.focus_mode = Control.FOCUS_NONE
    botao_como.pressed.connect(func() -> void:
        var tela = TelaComandosScript.new()
        tela.persistir_visto = false
        tela.texto_botao = "Entendi, voltar"
        tela.fechar_com_esc = true
        add_child(tela)
        tela.mostrar())
    var centro_como := CenterContainer.new()
    centro_como.add_child(botao_como)
    caixa.add_child(centro_como)
    # N21: lente/glitch tambem ajustavel na pausa, na hora
    var botao_lente := Button.new()
    botao_lente.name = "BotaoLentePausa"
    botao_lente.custom_minimum_size = Vector2(300, 48)
    botao_lente.add_theme_font_size_override("font_size", 20)
    botao_lente.add_theme_color_override("font_color",
        Color(0.16, 0.18, 0.28))
    botao_lente.focus_mode = Control.FOCUS_NONE
    botao_lente.text = "Lente/glitch: " + PrefsAcessibilidade \
        .rotulo(PrefsAcessibilidade.intensidade_lente())
    botao_lente.pressed.connect(func() -> void:
        var atual: float = \
            PrefsAcessibilidade.intensidade_lente()
        var prox := 0.5 if atual >= 0.99 else \
            (0.0 if atual > 0.01 else 1.0)
        PrefsAcessibilidade.definir_intensidade_lente(prox)
        if _logica and _logica._lente_estresse:
            _logica._lente_estresse.definir_intensidade(prox)
        botao_lente.text = "Lente/glitch: " \
            + PrefsAcessibilidade.rotulo(prox)
        Audio.efeito("select"))
    var centro_lente := CenterContainer.new()
    centro_lente.add_child(botao_lente)
    caixa.add_child(centro_lente)
    # N20: duracao/pausa/save comunicados na pausa tambem
    var nota := Label.new()
    nota.text = "Cada dia dura cerca de 45 minutos reais.\n" \
        + "Pode pausar, salvar aqui e voltar depois.\n" \
        + "Versão de teste: build nova pode recomeçar."
    nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    nota.add_theme_font_size_override("font_size", 15)
    nota.add_theme_color_override("font_color",
        Color(0.36, 0.18, 0.14))
    caixa.add_child(nota)


func _alternar_pausa() -> void:
    if _pausa.visible:
        _fechar_pausa()
    else:
        _pausa.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _atualizar_congelamento_modal()

func _fechar_pausa() -> void:
    Audio.efeito("confirme", -4.0)
    _pausa.visible = false
    # leitura aberta por baixo continua modal/congelada
    _atualizar_congelamento_modal()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE \
        if _leitura_aberta() or (_inventario
            and _inventario.visible) or (_hud_nova
            and _hud_nova.modo_touch()) \
        else Input.MOUSE_MODE_CAPTURED

func _voltar_menu() -> void:
    Audio.efeito("confirme")
    if _pausa:
        _pausa.visible = false
    if _jogador:
        _jogador.congelado_modal = false
    get_tree().paused = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().change_scene_to_file("res://menu.tscn")

func _sair_jogo() -> void:
    get_tree().paused = false
    get_tree().quit()


## Fase A (assets/placeholders A1-A7 da lista aprovada): ids
## estaveis, origens registradas, APIs de estado/balao/celular
## e peso medido. Placeholder honesto, sem logica de jogo.
func _testar_fase_a() -> void:
    var medidas: Dictionary = _fase_a.medidas()
    # A1: geladeira/freezer cheios, ids do vocabulario da Fase C
    var a1_ids := ["leite", "ovo", "legume", "proteina", "fruta",
        "sobra", "proteina_congelada", "legume_congelado",
        "garrafa_agua"]
    var a1_ok: bool = _fase_a.ids_categoria("comida").size() >= 18
    for id in a1_ids:
        a1_ok = a1_ok and _fase_a.tem_item(id) \
            and (_fase_a.item(id)["no"] as Node3D).is_visible_in_tree()
    print("TESTE_FASE_A_A1_GELADEIRA comidas=",
        _fase_a.ids_categoria("comida").size(), " ids=", a1_ok,
        " ", "OK" if a1_ok else "FALHOU")
    # A2: panela/louca guardadas com origem de armario/gaveta
    var a2_ok: bool = _fase_a.ids_categoria("armario").size() >= 10
    for id in ["panela_guardada", "pratos_guardados",
            "talheres_guardados", "copos_guardados",
            "talheres_gaveta"]:
        a2_ok = a2_ok and _fase_a.tem_item(id) and \
            ("armario" in String(_fase_a.item(id)["origem"])
            or "gaveteiro" in String(_fase_a.item(id)["origem"]))
    print("TESTE_FASE_A_A2_ARMARIOS guardados=",
        _fase_a.ids_categoria("armario").size(), " origens=", a2_ok,
        " ", "OK" if a2_ok else "FALHOU")
    # A3: pote/tigela do gato, estado cheio/vazio por API
    # (Fase C: a tigela nasce vazia esperando a racao, C7)
    var a3_ok: bool = _fase_a.tem_item("pote_racao") \
        and _fase_a.tem_item("tigela_gato") \
        and not _fase_a.tigela_gato_cheia()
    _fase_a.definir_tigela_gato(true)
    a3_ok = a3_ok and _fase_a.tigela_gato_cheia()
    _fase_a.definir_tigela_gato(false)
    a3_ok = a3_ok and not _fase_a.tigela_gato_cheia()
    print("TESTE_FASE_A_A3_GATO pote_tigela_estado=", a3_ok,
        " ", "OK" if a3_ok else "FALHOU")
    # A4 (Ajuste 3): amostra saiu do jogo normal -- sem item
    # comida_estado e sem no FotoEstado_*; os 4 estados so
    # existem na foto de validacao preparar_foto_estados()
    # (screenshot fase_a_estados, nao chamada aqui p/ nao
    # criar as 4 panelas da foto na cena da suite)
    var foto_estados := 0
    var pilha_a4: Array = [self]
    while not pilha_a4.is_empty():
        var no_a4: Node = pilha_a4.pop_back()
        pilha_a4.append_array(no_a4.get_children())
        if String(no_a4.name).begins_with("FotoEstado_"):
            foto_estados += 1
    var a4_ok: bool = not _fase_a.tem_item("comida_estado") \
        and foto_estados == 0
    print("TESTE_FASE_A_A4_ESTADOS sem_amostra_no_jogo=",
        a4_ok, " foto_estados_nos=", foto_estados,
        " ", "OK" if a4_ok else "FALHOU")
    # A5: 6 demandas + 3 grupos, visiveis so com o PC ligado
    var a5_ok: bool = _fase_a.ids_categoria("trabalho").size() == 9 \
        and not _fase_a.cartoes_visiveis()
    _casa.alternar("escritorio_pc")
    _fase_a._process(0.0)
    a5_ok = a5_ok and _fase_a.cartoes_visiveis()
    _casa.sair_pc()
    _fase_a._process(0.0)
    a5_ok = a5_ok and not _fase_a.cartoes_visiveis()
    print("TESTE_FASE_A_A5_CARTOES demandas_grupos_pc=", a5_ok,
        " ", "OK" if a5_ok else "FALHOU")
    # A6: balao sobre o filho, texto, some pela API
    var a6_ok: bool = _fase_a.mostrar_fala(_filho, "Bom dia!",
        30.0, 1.45) and _fase_a.fala_visivel() \
        and _fase_a.fala_texto() == "Bom dia!"
    _fase_a._process(0.0)
    a6_ok = a6_ok and _fase_a.fala_visivel()
    _fase_a.esconder_fala()
    a6_ok = a6_ok and not _fase_a.fala_visivel()
    print("TESTE_FASE_A_A6_BALAO mostra_texto_esconde=", a6_ok,
        " ", "OK" if a6_ok else "FALHOU")
    # A7 (HUD nova): tela limpa - celular nasce fechado,
    # relogio 05:30 na pilula, 9 barras no painel Status,
    # C/alternar abre e fecha o celular de tarefas
    # (teto 16,5k: conteudos da panela/pratos da Fase C moram
    # sob as raizes da Fase A e entram nesta conta)
    var a7_ok: bool = not _fase_a.celular_visivel() \
        and _fase_a.celular_relogio_texto() == "05:30" \
        and _fase_a.celular_necessidades() == 9
    a7_ok = a7_ok and _fase_a.alternar_celular() \
        and _fase_a.celular_visivel() \
        and not _fase_a.alternar_celular() \
        and not _fase_a.celular_visivel()
    print("TESTE_FASE_A_A7_CELULAR hud_alterna=", a7_ok,
        " itens=", medidas["itens"], " meshes=", medidas["meshes"],
        " triangulos=", medidas["triangulos"],
        " ", "OK" if a7_ok and int(medidas["triangulos"]) < 16500
        else "FALHOU")

## HUD nova: inventario pausa estilo Sims, celular so
## tarefas, barras so no retratil de status, badge, touch.
func _testar_hud() -> void:
    if _hud_nova == null or _leitura_aberta():
        print("TESTE_HUD_INVENTARIO_PAUSA sem_hud FALHOU")
        return
    if _pausa.visible:
        _fechar_pausa()
    if _inventario.visible:
        _fechar_inventario()
    var hora_antes: float = _logica.hora_min if _logica else 0.0
    var energia_antes: float = float(_logica.mae.get(
        "energia", 0.0)) if _logica else 0.0
    var abriu: bool = _abrir_inventario()
    var pausou: bool = abriu and _inventario.visible \
        and get_tree().paused and _modal_aberto()
    await get_tree().create_timer(0.35).timeout
    var congelou: bool = _logica == null or (
        absf(_logica.hora_min - hora_antes) < 0.01
        and absf(float(_logica.mae.get("energia", 0.0))
            - energia_antes) < 0.01)
    _fechar_inventario()
    var retomou: bool = not get_tree().paused
    # escolher peca despausa p/ o posicionamento fantasma
    var escolheu := false
    if _abrir_inventario() and not _pecas["planta_2"]["colocada"]:
        _escolher_do_inventario("planta_2")
        escolheu = _posicionando == "planta_2" \
            and not get_tree().paused \
            and not _inventario.visible
        _cancelar_posicionamento(false)
    _desativar_modo_inventario()  # K47: sem camera vazando
    print("TESTE_HUD_INVENTARIO_PAUSA abriu=", abriu,
        " pausou=", pausou, " congelou=", congelou,
        " retomou=", retomou, " escolheu_despausa=", escolheu,
        " ", "OK" if pausou and congelou and retomou
        and escolheu else "FALHOU")
    # celular so tarefas / barras so no status / badge
    _hud_nova.definir_dados("10:00", "Dia 1 · teste",
        {"Energia": 10.0, "Fome": 80.0, "Sede": 80.0,
            "Higiene": 80.0, "Banheiro": 80.0, "Beleza": 80.0,
            "Estresse": 20.0, "Filho": 80.0, "Gato": 80.0},
        ["[agora] Café da manhã do filho (até 07:30)",
            "[hoje] Entregar o trabalho da manhã (até 12:00)",
            "[casa] Comprar leite"],
        "Saldo: R$ 100 · organização da casa 50")
    var badge: bool = _hud_nova.badge_critica_visivel()
    _hud_nova.definir_celular_visivel(true)
    var tarefas: String = _hud_nova.tarefas_texto()
    var celular_ok: bool = not _hud_nova.celular_tem_barras() \
        and tarefas.contains("Agora") \
        and tarefas.contains("Hoje") \
        and tarefas.contains("Casa") \
        and tarefas.find("Café da manhã") \
            < tarefas.find("Comprar leite") \
        and not tarefas.contains("[agora]")
    _hud_nova.definir_celular_visivel(false)
    _hud_nova.definir_status_visivel(true)
    var status_ok: bool = _hud_nova.status_visivel() \
        and _hud_nova.barras_status() == 9 \
        and not _hud_nova.badge_critica_visivel()
    _hud_nova.definir_status_visivel(false)
    print("TESTE_HUD_CELULAR_SEM_BARRAS celular=", celular_ok,
        " status_9_barras=", status_ok, " badge_critica=",
        badge, " ", "OK" if celular_ok and status_ok and badge
        else "FALHOU")
    if _logica and _logica.ativo:
        _logica._atualizar_celular(true)
    # touch: joystick soma entrada, arrasto gira a camera
    _hud_nova.definir_modo_touch(true)
    var yaw_antes: float = _jogador.rotation.y
    _jogador.definir_entrada_touch(Vector2(0, -1))
    var entrada_ok: bool = _jogador.get("_entrada_touch") \
        == Vector2(0, -1)
    _jogador.olhar_touch(Vector2(60, 0))
    var girou: bool = absf(_jogador.rotation.y - yaw_antes) > 0.05
    _jogador.definir_entrada_touch(Vector2.ZERO)
    _jogador.rotation.y = yaw_antes
    _jogador.set("_yaw", yaw_antes)
    _hud_nova.definir_modo_touch(false)
    _jogador.modo_touch = false
    print("TESTE_HUD_TOUCH joystick=", entrada_ok,
        " camera_arrasto=", girou, " ",
        "OK" if entrada_ok and girou else "FALHOU")


## Ajuste 1 (pedido do Lukas): sem texto flutuando
## desnecessario. Rotulo de objeto nao e criado; titulo/
## legenda de comodo e caixa de ajuda nao existem; guia
## so no H, com lembrete transparente no canto inferior
## direito; prompt contextual limpo, um secundario por
## vez, nada atras de painel. Ficam: balao de fala, zzz,
## nota musical, letreiros do mercado/taxi, tela do PC.
func _testar_ajuste1() -> void:
    # varre a arvore: Label3D fora da lista branca = 0
    # (conta mesmo invisivel: nao criar e a regra)
    var permitidos := ["BalaoFala", "CartoesTrabalho",
        "Mercado", "PontoTaxi", "Exterior_proto_oculto",
        # K9: letreiro da placa de taxi na rua (sinalizacao)
        "PracinhaK9",
        # Ajuste 4: rotulo colado na embalagem (cafe/acucar),
        # nao texto flutuante
        "CaixaCafe", "PoteAcucar",
        # Lista 6 C3: rotulo colado nos pacotes da despensa
        "Despensa_arroz", "Despensa_feijao",
        "Despensa_pao_frances", "Despensa_farinha_trigo",
        "Despensa_farinha_mandioca",
        "Despensa_chocolate_po", "Despensa_fermento"]
    var infratores: Array = []
    var total_3d := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if not (no is Label3D):
            continue
        total_3d += 1
        var rotulo := no as Label3D
        if rotulo.text in ["z z z", "♪"] \
                or rotulo.name == "ZzzSoneca" \
                or rotulo.name.begins_with("Placa_"):
            continue
        var ancestral: Node = rotulo
        var liberado := false
        while ancestral:
            if String(ancestral.name) in permitidos \
                    or String(ancestral.name).begins_with(
                        "FotoEstado_"):
                liberado = true
                break
            ancestral = ancestral.get_parent()
        if not liberado:
            infratores.append("%s:%s" % [rotulo.name,
                rotulo.text])
    var sem_rotulos: bool = infratores.is_empty()
    # titulo/legenda/caixa de ajuda nao foram criados;
    # trocar de comodo nao mostra nada na tela
    _jogador.ir_para(B(2.0, 4.9, 0.15), B(3.3, 5.6, 1.0))
    _atualizar_comodo_atual()
    var comodo_sem_texto: bool = _titulo == null \
        and _legenda == null and _ajuda == null \
        and _ponto_atual == "Cozinha e jantar"
    # devolve a mae ao ponto inicial canonico (fora de
    # casa, mirando a porta) p/ a suite de interacao
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _atualizar_comodo_atual()
    _atualizar_mira()
    # indicador H: canto inferior direito, transparente,
    # sem cobrir o botao de acao touch
    var indicador: Button = _hud_nova.indicador_guia()
    var tela := get_viewport().get_visible_rect().size
    var ret := indicador.get_global_rect() \
        if indicador else Rect2()
    var cor_h: Color = indicador.get_theme_color(
        "font_color") if indicador else Color.WHITE
    _hud_nova.definir_modo_touch(true)
    var botao_touch: Control = _hud_nova.get("_botao_acao")
    var nao_cobre_touch: bool = botao_touch != null \
        and not ret.intersects(
            botao_touch.get_global_rect())
    _hud_nova.definir_modo_touch(false)
    _jogador.modo_touch = false
    var indicador_ok: bool = indicador != null \
        and indicador.visible \
        and indicador.text.contains("H") \
        and indicador.anchor_right == 1.0 \
        and indicador.anchor_bottom == 1.0 \
        and cor_h.a < 1.0 \
        and ret.position.x > tela.x * 0.7 \
        and ret.end.y > tela.y * 0.85 \
        and nao_cobre_touch
    # H de verdade abre/fecha; Esc fecha sem abrir pausa
    _hud_nova.definir_ajuda_visivel(false)
    await _apertar_tecla(KEY_H)
    var h_abriu: bool = _hud_nova.ajuda_visivel()
    await _apertar_tecla(KEY_H)
    var h_fechou: bool = not _hud_nova.ajuda_visivel()
    await _apertar_tecla(KEY_H)
    await _apertar_tecla(KEY_ESCAPE)
    var esc_fechou: bool = not _hud_nova.ajuda_visivel() \
        and not (_pausa and _pausa.visible)
    # prompt limpo: E a -196, secundario a -238 (barra
    # topo -122), um secundario por vez, nada atras de
    # painel aberto
    var secundarios := _prompts_secundarios()
    var fileiras_ok: bool = _prompt.offset_top == -196.0
    for rotulo in secundarios:
        fileiras_ok = fileiras_ok \
            and rotulo.offset_top == -238.0
    # prompt longo de "carregando" cabe em 1280: caixa de
    # 1180 com quebra, fonte reduzida, 2a linha sem encostar
    # na barra (-122) e topo parado em -196; curto volta ao
    # tamanho de sempre
    _definir_prompt("Xícara limpa — pouse na bancada e "
        + "pegue a caixa de café · Carregando: xícara da "
        + "mãe · vermelho = não cabe · R/Q gira · F devolve")
    var prompt_longo_ok: bool = _prompt.size.x <= 1180.0 \
        and _prompt.offset_left >= -590.0 \
        and _prompt.offset_right <= 590.0 \
        and _prompt.autowrap_mode \
        == TextServer.AUTOWRAP_WORD_SMART \
        and _prompt.get_theme_font_size("font_size") == 20 \
        and _prompt.offset_top == -196.0 \
        and _prompt.offset_bottom <= -132.0
    _definir_prompt("E — teste ajuste1")
    prompt_longo_ok = prompt_longo_ok \
        and _prompt.get_theme_font_size("font_size") == 23 \
        and _prompt.size.y == 40.0 \
        and _prompt.offset_top == -196.0
    var textos_antes: Array = []
    for rotulo in secundarios:
        textos_antes.append([rotulo.text, rotulo.visible])
        rotulo.text = "T — teste ajuste1"
        rotulo.visible = true
    _arbitrar_prompts()
    var visiveis := 0
    for rotulo in secundarios:
        if rotulo.visible:
            visiveis += 1
    var um_secundario: bool = secundarios.size() >= 2 \
        and visiveis == 1
    _prompt.text = "E — teste ajuste1"
    _prompt.visible = true
    _hud_nova.definir_status_visivel(true)
    _arbitrar_prompts()
    var sem_vazamento: bool = not _prompt.visible
    for rotulo in secundarios:
        sem_vazamento = sem_vazamento and not rotulo.visible
    _hud_nova.definir_status_visivel(false)
    for i in secundarios.size():
        secundarios[i].text = textos_antes[i][0]
        secundarios[i].visible = textos_antes[i][1]
    _aviso_ate = 0.0
    _atualizar_prompt()
    if _logica and _logica.ativo:
        _logica._atualizar_prompt_logica()
    var ok: bool = sem_rotulos and comodo_sem_texto \
        and indicador_ok and h_abriu and h_fechou \
        and esc_fechou and fileiras_ok and um_secundario \
        and sem_vazamento and prompt_longo_ok
    print("TESTE_AJUSTE1_SEM_ROTULOS label3d_total=",
        total_3d, " infratores=", infratores,
        " comodo_sem_texto=", comodo_sem_texto,
        " indicador_h=", indicador_ok,
        " h_abre_fecha_esc=", h_abriu and h_fechou
            and esc_fechou,
        " fileiras_prompt=", fileiras_ok,
        " prompt_longo_cabe=", prompt_longo_ok,
        " prompt_um_secundario=", um_secundario,
        " sem_vazamento_painel=", sem_vazamento, " ",
        "OK" if ok else "FALHOU")


## Retangulos 2D (centro, eixos unitarios, meias-medidas)
## se cruzam? Separating axis, p/ o arco da folha x perna
## da bancada no Ajuste 2.
func _retangulos_cruzam(c1: Vector2, eixos1: Array,
        meia1: Vector2, c2: Vector2, eixos2: Array,
        meia2: Vector2) -> bool:
    for eixo in eixos1 + eixos2:
        var d := absf((c2 - c1).dot(eixo))
        var r1 := meia1.x * absf(eixos1[0].dot(eixo)) \
            + meia1.y * absf(eixos1[1].dot(eixo))
        var r2 := meia2.x * absf(eixos2[0].dot(eixo)) \
            + meia2.y * absf(eixos2[1].dot(eixo))
        if d > r1 + r2:
            return false
    return true


## Ajuste 2 (pedido das filhas): porta do armario baixo
## abre e nao fecha porque atravessa. Duas causas:
## A) mira atravessava a folha aberta e acertava a panela
## atras (prompt nunca virava fechar) e _alguma_aberta
## liberava item atras da folha fechada vizinha;
## B) folha direita aberta a 105 graus entrava na perna
## leste da bancada em L. Correcao B: folha direita mais
## estreita + enchimento de canto + teto de 90 graus
## (cozinha_interativa). Aqui: mira/E reais nas duas
## folhas com a panela guardada, panela pelo vao, folha
## fechada vizinha bloqueando (baixo e alto), C5 com
## panela na mao, geladeira/micro/forno sem regressao e
## arco amostrado sem cruzar a perna leste.
func _testar_ajuste2() -> void:
    var esq := "armario_baixo:Pivo_Porta_Esquerda"
    var dir := "armario_baixo:Pivo_Porta_Direita"
    var alto_esq := "armario_alto:Pivo_Porta_Esquerda"
    var alto_dir := "armario_alto:Pivo_Porta_Direita"
    var gel := "geladeira:Pivo_Porta_Geladeira"
    var micro := "microondas:Pivo_Porta_Microondas"
    var forno := "fogao_forno:Pivo_Porta_Forno"
    var filho_ativo: bool = _filho.ativo
    var gato_ativo: bool = _gato.ativo
    var filho_pos: Vector3 = _filho.global_position
    var gato_pos: Vector3 = _gato.global_position
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    for id in [esq, dir, alto_esq, alto_dir, gel, micro,
            forno]:
        if _cozinha.esta_aberto(id):
            _cozinha.alternar(id, true)
    var panela_guardada: bool = _rotina.local_item(
        "panela_guardada") == "armario_baixo" \
        and _rotina.carregando() == ""
    # B) geometria: angulo, folha estreita, enchimento e
    # arco amostrado (0-90, passo 2,5) x perna leste
    # (FIXOS x 3,77-4,42, planta y 4,53-5,26, altura 0,97)
    var art_dir: Dictionary = _cozinha._articulados[dir]
    var pivo_dir: Node3D = art_dir["pivo"]
    var forma_dir: CollisionShape3D = art_dir["forma"]
    var tamanho_dir: Vector3 = (forma_dir.shape
        as BoxShape3D).size
    var modulo_baixo := _cozinha.get_node(
        "Modulo_armario_baixo") as Node3D
    var enchimento := modulo_baixo.get_node_or_null(
        "EnchimentoCanto_BaixoDireita") as MeshInstance3D
    var cruza_perna := false
    var max_x_sul := 0.0
    var rot_fechado: Vector3 = art_dir["rot_fechado"]
    for i in 37:
        pivo_dir.rotation.y = rot_fechado.y \
            + deg_to_rad(float(i) * 2.5)
        await get_tree().process_frame
        var centro := pivo_dir.global_transform \
            * forma_dir.position
        var base := pivo_dir.global_transform.basis
        var eixos := [Vector2(base.x.x, -base.x.z).normalized(),
            Vector2(base.z.x, -base.z.z).normalized()]
        if centro.y - tamanho_dir.y * 0.5 < 0.97 \
                and _retangulos_cruzam(
                    Vector2(centro.x, -centro.z), eixos,
                    Vector2(tamanho_dir.x, tamanho_dir.z) * 0.5,
                    Vector2(4.095, 4.895),
                    [Vector2.RIGHT, Vector2.UP],
                    Vector2(0.325, 0.365)):
            cruza_perna = true
        for filho in pivo_dir.get_children():
            if filho is MeshInstance3D:
                var mi := filho as MeshInstance3D
                var aabb := mi.get_aabb()
                for j in 8:
                    var canto := aabb.position + Vector3(
                        aabb.size.x if j & 1 else 0.0,
                        aabb.size.y if j & 2 else 0.0,
                        aabb.size.z if j & 4 else 0.0)
                    var global: Vector3 = \
                        mi.global_transform * canto
                    if -global.z <= 5.26:
                        max_x_sul = maxf(max_x_sul, global.x)
    pivo_dir.rotation = rot_fechado
    var folga_perna := 3.77 - max_x_sul
    var geometria_ok: bool = panela_guardada \
        and _cozinha.angulo_abertura(dir) == 90.0 \
        and _cozinha.angulo_abertura(esq) == 105.0 \
        and tamanho_dir.x > 0.44 and tamanho_dir.x < 0.48 \
        and enchimento != null \
        and absf((enchimento.mesh as BoxMesh).size.x
            - 0.124) < 0.001 \
        and not cruza_perna and folga_perna > 0.003
    # A) esquerda: abre, mira a folha aberta com a panela
    # atras no mesmo raio = fechar (nao pegar panela), fecha
    var mira := await _rotina_e(Vector2(3.55, 4.65),
        Vector2(2.95, 5.24), 0.45)
    var esq_abriu: bool = mira == "cozinha:" + esq \
        and _cozinha.esta_aberto(esq)
    await get_tree().create_timer(0.65).timeout
    # fecha mirando a folha aberta de perto, em frente ao
    # armario: o driver antigo (1,60; 3,60) sobre a mesa
    # de jantar deixava a folha na borda do alcance de
    # 1,6 m -- a mira acendia num frame e sumia no E, a
    # esquerda nunca fechava e o resto do check (vizinha,
    # forno, panela guardada) caia em cascata
    mira = await _rotina_mirar(Vector2(3.05, 4.55),
        Vector2(2.58, 5.00), 0.80)
    var esq_folha_vence: bool = mira == "cozinha:" + esq \
        and _prompt.text.contains("fechar") \
        and not _prompt.text.contains("panela")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    var esq_fechou: bool = not _cozinha.esta_aberto(esq) \
        and _rotina.local_item("panela_guardada") \
            == "armario_baixo"
    # panela pelo vao aberto continua pegando; devolve
    await _rotina_e(Vector2(3.55, 4.65),
        Vector2(2.95, 5.24), 0.45)
    await get_tree().create_timer(0.65).timeout
    mira = await _rotina_mirar(Vector2(2.95, 4.90),
        Vector2(2.95, 5.59), 0.56)
    var vao_ok: bool = mira == "rotina:panela_guardada" \
        and _prompt.text.contains("pegar a panela")
    await _apertar_e()
    vao_ok = vao_ok \
        and _rotina.carregando() == "panela_guardada"
    # C5: com a panela na mao, folha direita abre/fecha
    # mirando a folha e a panela continua na mao
    mira = await _rotina_mirar(Vector2(3.10, 4.60),
        Vector2(3.49, 5.282), 0.47)
    var c5_ok: bool = mira == "cozinha:" + dir \
        and _prompt.text.contains("abrir") \
        and _prompt.text.contains("continua na mão")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    c5_ok = c5_ok and _cozinha.esta_aberto(dir) \
        and _rotina.carregando() == "panela_guardada"
    mira = await _rotina_mirar(Vector2(3.05, 4.65),
        Vector2(3.72, 5.05), 0.47)
    c5_ok = c5_ok and mira == "cozinha:" + dir \
        and _prompt.text.contains("fechar") \
        and _prompt.text.contains("continua na mão")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    c5_ok = c5_ok and not _cozinha.esta_aberto(dir) \
        and _rotina.carregando() == "panela_guardada"
    # devolve a panela pelo vao e fecha a esquerda na folha
    await _rotina_e(Vector2(2.95, 4.90),
        Vector2(2.95, 5.59), 0.56)
    vao_ok = vao_ok and _rotina.local_item(
        "panela_guardada") == "armario_baixo" \
        and _rotina.carregando() == ""
    # fecha mirando a folha aberta de perto, em frente ao
    # armario: o driver antigo (1,60; 3,60) sobre a mesa
    # de jantar deixava a folha na borda do alcance de
    # 1,6 m -- a mira acendia num frame e sumia no E, a
    # esquerda nunca fechava e o resto do check (vizinha,
    # forno, panela guardada) caia em cascata
    mira = await _rotina_mirar(Vector2(3.05, 4.55),
        Vector2(2.58, 5.00), 0.80)
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    esq_fechou = esq_fechou and mira == "cozinha:" + esq \
        and not _cozinha.esta_aberto(esq)
    # direita sozinha aberta: panela atras da esquerda
    # fechada nao e miravel nem pegavel pela diagonal
    mira = await _rotina_e(Vector2(3.10, 4.60),
        Vector2(3.49, 5.282), 0.47)
    var dir_abriu: bool = mira == "cozinha:" + dir \
        and _cozinha.esta_aberto(dir) \
        and not _cozinha.esta_aberto(esq)
    await get_tree().create_timer(0.65).timeout
    mira = await _rotina_mirar(Vector2(3.75, 4.55),
        Vector2(2.95, 5.59), 0.56)
    var vizinha_bloqueia: bool = \
        mira != "rotina:panela_guardada" \
        and not _prompt.text.contains("pegar a panela")
    await _apertar_e()
    vizinha_bloqueia = vizinha_bloqueia \
        and _rotina.local_item("panela_guardada") \
            == "armario_baixo" \
        and _rotina.carregando() == ""
    mira = await _rotina_mirar(Vector2(3.05, 4.65),
        Vector2(3.72, 5.05), 0.47)
    var dir_fechou: bool = mira == "cozinha:" + dir \
        and _prompt.text.contains("fechar")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    dir_fechou = dir_fechou \
        and not _cozinha.esta_aberto(dir) \
        and _rotina.local_item("panela_guardada") \
            == "armario_baixo"
    # alto por lado: copo da mae (lado direito) bloqueado
    # com so a esquerda aberta; com a direita aberta, mira
    await _rotina_e(Vector2(3.55, 4.85),
        Vector2(2.95, 5.54), 1.80)
    await get_tree().create_timer(0.65).timeout
    var alto_ok: bool = _cozinha.esta_aberto(alto_esq) \
        and not _cozinha.esta_aberto(alto_dir)
    var no_copo: Node3D = _rotina.item("copo_mae")["no"]
    mira = await _rotina_mirar(Vector2(2.70, 4.90),
        _planta_no(no_copo), no_copo.global_position.y + 0.05)
    alto_ok = alto_ok and mira != "rotina:copo_mae"
    await _rotina_e(Vector2(2.90, 4.90),
        Vector2(3.75, 5.54), 1.80)
    await get_tree().create_timer(0.65).timeout
    mira = await _rotina_mirar(
        Vector2(no_copo.global_position.x, 4.90),
        _planta_no(no_copo), no_copo.global_position.y + 0.05)
    alto_ok = alto_ok and _cozinha.esta_aberto(alto_dir) \
        and mira == "rotina:copo_mae"
    # geladeira/micro/forno sem regressao: pelo vao pega/
    # mira, mirando a folha aberta fecha
    mira = await _rotina_e(Vector2(3.00, 4.85),
        Vector2(3.73, 4.09), 0.80)
    await get_tree().create_timer(0.65).timeout
    var gel_ok: bool = mira == "cozinha:" + gel \
        and _cozinha.esta_aberto(gel)
    mira = await _rotina_mirar(Vector2(2.95, 4.60),
        Vector2(4.10, 4.29), 0.63)
    gel_ok = gel_ok and mira == "rotina:proteina"
    mira = await _rotina_mirar(Vector2(3.00, 4.85),
        Vector2(3.32, 3.55), 0.20)
    gel_ok = gel_ok and mira == "cozinha:" + gel \
        and _prompt.text.contains("fechar")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    gel_ok = gel_ok and not _cozinha.esta_aberto(gel)
    mira = await _rotina_e(Vector2(3.10, 4.65),
        Vector2(4.10, 4.90), 1.12)
    await get_tree().create_timer(0.65).timeout
    var micro_ok: bool = mira == "cozinha:" + micro \
        and _cozinha.esta_aberto(micro)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(3.75, 5.13), 1.12)
    micro_ok = micro_ok and mira == "cozinha:" + micro \
        and _prompt.text.contains("fechar")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    micro_ok = micro_ok and not _cozinha.esta_aberto(micro)
    mira = await _rotina_e(Vector2(1.05, 4.30),
        Vector2(1.05, 5.27), 0.45)
    await get_tree().create_timer(0.65).timeout
    var forno_ok: bool = mira == "cozinha:" + forno \
        and _cozinha.esta_aberto(forno)
    mira = await _rotina_mirar(Vector2(1.05, 4.30),
        Vector2(1.05, 4.95), 0.15)
    forno_ok = forno_ok and mira == "cozinha:" + forno \
        and _prompt.text.contains("fechar")
    await _apertar_e()
    await get_tree().create_timer(0.65).timeout
    forno_ok = forno_ok and not _cozinha.esta_aberto(forno)
    # restaura o estado p/ o resto da suite
    for id in [esq, dir, alto_esq, alto_dir, gel, micro,
            forno]:
        if _cozinha.esta_aberto(id):
            _cozinha.alternar(id, true)
    _filho.global_position = filho_pos
    _gato.global_position = gato_pos
    _filho.definir_ativo(filho_ativo)
    _gato.definir_ativo(gato_ativo)
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _atualizar_comodo_atual()
    _aviso_ate = 0.0
    _atualizar_mira()
    var ok: bool = geometria_ok and esq_abriu \
        and esq_folha_vence and esq_fechou and vao_ok \
        and c5_ok and dir_abriu and vizinha_bloqueia \
        and dir_fechou and alto_ok and gel_ok \
        and micro_ok and forno_ok
    print("TESTE_AJUSTE2_PORTA_ARMARIO_FECHA geometria=",
        geometria_ok, " angulo_dir=",
        _cozinha.angulo_abertura(dir),
        " folha_dir_largura=", snappedf(tamanho_dir.x, 0.001),
        " folga_perna=", snappedf(folga_perna, 0.001),
        " cruza_perna=", cruza_perna,
        " esq_abre_folha_fecha=", esq_abriu
            and esq_folha_vence and esq_fechou,
        " panela_pelo_vao=", vao_ok,
        " c5_panela_na_mao=", c5_ok,
        " dir_abre_fecha=", dir_abriu and dir_fechou,
        " vizinha_fechada_bloqueia=", vizinha_bloqueia,
        " alto_por_lado=", alto_ok,
        " geladeira=", gel_ok, " micro=", micro_ok,
        " forno=", forno_ok, " ",
        "OK" if ok else "FALHOU")


## Panelas (instancias de panela.glb) na cena do jogo
## normal: conta Panela_Corpo fora das raizes FotoEstado_*
## da ferramenta de validacao preparar_foto_estados().
func _panelas_na_cena() -> Dictionary:
    var panelas: Array = []
    var foto := 0
    var pilha: Array = [self]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        pilha.append_array(no.get_children())
        if String(no.name).begins_with("FotoEstado_"):
            foto += 1
            continue
        if no.name == "Panela_Corpo":
            panelas.append(no)
    return {"panelas": panelas, "foto_estados": foto}


## Ajuste 3 (pedido das filhas): panela solta duplicada.
## Era a amostra A4 comida_estado na bancada norte; saiu do
## jogo normal e sobrou uma panela so (panela_guardada, com
## conteudo/vapor da rotina). preparar_foto_estados fica so
## como ferramenta de validacao (screenshot fase_a_estados),
## fora do jogo normal e do save. Save antigo com
## comida_amostra carrega ignorando a chave (aviso, sem
## fantasma). Canto (3,82; 5,58) livre p/ o cafe (item 4) e
## pouso do gato na bancada leste sem bloqueio.
## cozinhar=true so no atalho --teste-ajuste3 (processo
## encerra depois; na suite quem prova cozinhar e a Fase C,
## sem sujar o estado dela aqui).
func _testar_ajuste3(cozinhar := false) -> void:
    var censo := _panelas_na_cena()
    var panelas: Array = censo["panelas"]
    var no_panela: Node3D = _rotina.item(
        "panela_guardada")["no"]
    var unica_e_guardada: bool = panelas.size() == 1 \
        and no_panela.is_ancestor_of(panelas[0])
    var sem_amostra: bool = not _fase_a.tem_item(
            "comida_estado") \
        and not _rotina.tem_item("comida_estado") \
        and int(censo["foto_estados"]) == 0
    # canto da bancada liberado + pouso do gato livre: a
    # unica panela esta no armario, longe dos dois pontos
    var pos_panela := (panelas[0] as Node3D).global_position \
        if panelas.size() == 1 else Vector3(99, 99, 99)
    var canto_livre: bool = Vector2(pos_panela.x,
            -pos_panela.z).distance_to(
            Vector2(3.82, 5.58)) > 0.35 \
        and pos_panela.y < 0.90
    var pouso: Vector3 = _gato._alvo3d("bancada_leste")
    var gato_livre: bool = pouso == Vector3(3.55, 0.98,
            -5.60) \
        and Vector2(pos_panela.x, pos_panela.z).distance_to(
            Vector2(pouso.x, pouso.z)) > 0.35
    # panela verdadeira guardada, com conteudo/vapor dela
    var conteudo: Dictionary = _rotina.item(
        "panela_guardada")["conteudo"]
    var guardada_ok: bool = _rotina.local_item(
            "panela_guardada") == "armario_baixo" \
        and _rotina.carregando() == "" \
        and conteudo.has("raiz") and conteudo.has("disco") \
        and conteudo.has("vapor") \
        and not (conteudo["raiz"] as Node3D).visible
    # save novo sem a chave; save antigo com comida_amostra
    # (valor valido ou lixo) carrega sem erro/fantasma e o
    # proximo save ja nao regrava a chave
    var dados: Dictionary = _fase_a.estado_save()
    var save_ok: bool = not dados.has("comida_amostra")
    for legado in ["pronta", 123]:
        var antigo: Dictionary = dados.duplicate(true)
        antigo["comida_amostra"] = legado
        _fase_a.aplicar_estado_save(antigo)
        save_ok = save_ok \
            and not _fase_a.tem_item("comida_estado") \
            and _panelas_na_cena()["panelas"].size() == 1 \
            and not _fase_a.estado_save().has(
                "comida_amostra") \
            and _fase_a.tigela_gato_cheia() == bool(
                dados["tigela_gato_cheia"])
    # cozinhar na panela verdadeira: conteudo + vapor nela
    var cozinhou := true
    if cozinhar:
        cozinhou = _rotina.pegar("proteina") \
            and _rotina._colocar_na_panela("proteina") \
            and _rotina.colocar_em("panela_guardada",
                "fogao", Vector3(1.20, 0.90, -5.41))
        _rotina.avancar_tempo(26.0)  # TEMPOS fogao: 25+20
        cozinhou = cozinhou \
            and _rotina.estado_item("panela_guardada") \
                == "pronta" \
            and (conteudo["raiz"] as Node3D).visible \
            and (conteudo["vapor"] as Node3D).visible \
            and _panelas_na_cena()["panelas"].size() == 1
    var ok: bool = unica_e_guardada and sem_amostra \
        and canto_livre and gato_livre and guardada_ok \
        and save_ok and cozinhou
    print("TESTE_AJUSTE3_UMA_PANELA panelas_na_cena=",
        panelas.size(), " unica_e_guardada=",
        unica_e_guardada, " sem_amostra=", sem_amostra,
        " canto_bancada_livre=", canto_livre,
        " pouso_gato_livre=", gato_livre,
        " guardada_conteudo_vapor=", guardada_ok,
        " save_antigo_ignorado=", save_ok,
        " cozinhou_na_verdadeira=", cozinhou
            if cozinhar else "suite_fase_c",
        " ", "OK" if ok else "FALHOU")


## Ajuste 4 + K44 (pedidos do Lukas): cafe completo na
## ordem logica -- o ingrediente vai ate o recipiente.
## Sequencia real mira/E/F: xicara limpa do armario alto
## pousada na bancada -> pegar a caixa de cafe -> E
## mirando a xicara poe o cafe -> F devolve a caixa ->
## pegar o pote de acucar (obrigatorio) -> E mirando a
## xicara poe o acucar -> F devolve o pote -> pegar a
## xicara -> micro-ondas porta aberta -> fechar -> pronto
## automatico (avancar_tempo, porta aberta pausa) ->
## abrir/pegar -> beber E/T, e so entao o K37 paga
## (repetido rende menos). Recusas: gesto antigo (xicara
## na mao mirando caixa/pote nao aplica), acucar antes do
## cafe, xicara suja, micro ocupado nos dois sentidos,
## panela de metal, atalho antigo da bancada aposentado,
## save do estado sem duplicar, lavar zera.
## Restaura copo/portas/logica p/ o resto da suite.
func _testar_ajuste4() -> void:
    var alto_dir := "armario_alto:Pivo_Porta_Direita"
    var baixo_esq := "armario_baixo:Pivo_Porta_Esquerda"
    var gel := "geladeira:Pivo_Porta_Geladeira"
    var micro := "microondas:Pivo_Porta_Microondas"
    var filho_ativo: bool = _filho.ativo
    var gato_ativo: bool = _gato.ativo
    var filho_pos: Vector3 = _filho.global_position
    var gato_pos: Vector3 = _gato.global_position
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    _jogador.parar_animacao(false)
    for id in [alto_dir, baixo_esq, gel, micro]:
        if _cozinha.esta_aberto(id):
            _cozinha.alternar(id, true)
    # snapshot da logica (beber paga de verdade no teste)
    var mae_antes: Dictionary = _logica.mae.duplicate()
    var filho_nec_antes: Dictionary = _logica.filho_nec.duplicate()
    var gato_nec_antes: Dictionary = _logica.gato_nec.duplicate()
    var ativo_antes: bool = _logica.ativo
    var hora_antes: float = _logica.hora_min
    var estado_antes: String = _logica.estado
    var cafe_dia_antes: int = _logica._cafe_dia
    var cafe_timer_antes: float = _logica._cafe_timer
    var cafe_segura_antes: float = _logica._cafe_segura_ate_min
    var cafe_ultimo_antes: float = _logica._cafe_ultimo_min
    # suite nasce com a logica inativa (Fase D liga depois):
    # liga so p/ o K37 pagar ao beber, restaura no fim
    _logica.ativo = true
    _logica.estado = "dia"
    _logica.hora_min = 600.0
    _logica._evento_timer = 9999.0
    _logica._respiro_t = 9999.0
    _logica.mae = {"energia": 50.0, "fome": 80.0,
        "sede": 50.0, "higiene": 70.0, "banheiro": 30.0,
        "beleza": 55.0, "estresse": 10.0}
    _logica.filho_nec = {"fome": 10.0, "sede": 10.0,
        "atencao": 80.0, "tedio": 10.0, "sono": 10.0,
        "higiene": 10.0, "banheiro": 10.0}
    _logica.gato_nec = {"comida": 80.0, "agua": 100.0,
        "caixa": 0.0}
    _logica._cafe_dia = 0
    _logica._cafe_timer = 0.0
    var seq_antes := _cafe_concluido_seq
    var energia0 := 50.0
    # trio: posicoes do relatorio, rotulo colado legivel,
    # sem billboard/sombra, peso < 250 tris (com o disco/
    # vapor do copo)
    var caixa_no: Node3D = _rotina.item("caixa_cafe")["no"]
    var pote_no: Node3D = _rotina.item("pote_acucar")["no"]
    var rot_cafe := caixa_no.get_node_or_null(
        "RotuloCafe") as Label3D
    var rot_acucar := pote_no.get_node_or_null(
        "RotuloAcucar") as Label3D
    var tris_trio := 0
    var sem_sombra := true
    var raizes_trio: Array = [caixa_no, pote_no,
        _rotina.item("xicara_mae")["conteudo"]["raiz"]]
    for raiz in raizes_trio:
        var pilha_t: Array = [raiz]
        while not pilha_t.is_empty():
            var no_t: Node = pilha_t.pop_back()
            pilha_t.append_array(no_t.get_children())
            if no_t is MeshInstance3D:
                var mi_t := no_t as MeshInstance3D
                if mi_t.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
                    sem_sombra = false
                if mi_t.mesh:
                    for sup in mi_t.mesh.get_surface_count():
                        var arr := mi_t.mesh.surface_get_arrays(sup)
                        var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
                        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
                        tris_trio += (idx.size() if idx.size() > 0 else verts.size()) / 3
    var trio_ok: bool = caixa_no.global_position.distance_to(
            Vector3(3.02, 0.97, -5.68)) < 0.01 \
        and pote_no.global_position.distance_to(
            Vector3(3.30, 0.97, -5.68)) < 0.01 \
        and rot_cafe != null and rot_cafe.text == "café" \
        and rot_cafe.billboard == BaseMaterial3D.BILLBOARD_DISABLED \
        and rot_acucar != null and rot_acucar.text == "açúcar" \
        and rot_acucar.billboard == BaseMaterial3D.BILLBOARD_DISABLED \
        and sem_sombra and tris_trio < 250
    # K44 sem xicara pousada: prompt da caixa/pote ensina
    # a xicara limpa do armario alto pousada na bancada;
    # pegar o ingrediente e livre, F devolve pro trio
    var mira := await _rotina_mirar(Vector2(3.02, 4.85),
        Vector2(3.02, 5.68), 1.11)
    var sem_copo_ok: bool = mira == "rotina:caixa_cafe" \
        and _prompt.text.contains("xícara limpa") \
        and _prompt.text.contains("armário alto")
    await _apertar_e()
    # guia direto da rotina: o prompt principal pode ser
    # tomado por pedido do filho neste frame
    sem_copo_ok = sem_copo_ok \
        and _rotina.carregando() == "caixa_cafe" \
        and _rotina.passo_cafe().contains(
            "pousada na bancada primeiro")
    await _apertar_tecla(KEY_F)
    sem_copo_ok = sem_copo_ok and _rotina.carregando() == "" \
        and _rotina.local_item("caixa_cafe") == "bancada"
    mira = await _rotina_mirar(Vector2(3.30, 4.85),
        Vector2(3.30, 5.68), 1.04)
    sem_copo_ok = sem_copo_ok and mira == "rotina:pote_acucar" \
        and _prompt.text.contains("xícara limpa") \
        and _prompt.text.contains("armário alto")
    await _apertar_e()
    sem_copo_ok = sem_copo_ok \
        and _rotina.carregando() == "pote_acucar"
    await _apertar_tecla(KEY_F)
    sem_copo_ok = sem_copo_ok and _rotina.carregando() == "" \
        and _rotina.local_item("pote_acucar") == "bancada"
    mira = await _rotina_mirar(Vector2(3.22, 4.65),
        Vector2(4.10, 4.65), 0.55)
    var atalho_ok: bool = mira.begins_with("fixo:Bancada") \
        and _prompt.text.contains("xícara limpa") \
        and not _prompt.text.contains("preparar bebida")
    await _apertar_e()
    atalho_ok = atalho_ok and not _preparando \
        and _cafe_concluido_seq == seq_antes \
        and absf(float(_logica.mae["energia"]) - energia0) < 1.0
    # xicara limpa do armario alto (folha direita)
    await _rotina_e(Vector2(2.90, 4.90), Vector2(3.75, 5.54),
        1.80)
    await get_tree().create_timer(0.65).timeout
    var no_copo: Node3D = _rotina.item("xicara_mae")["no"]
    # xicara_mae mora no canto leste do armario (x 3,90):
    # de pe em x 3,90 a mae estaria dentro da perna da
    # bancada; mira na diagonal, como o jogador de verdade
    mira = await _rotina_e(Vector2(3.45, 5.00),
        _planta_no(no_copo), no_copo.global_position.y + 0.05)
    var pegou_copo: bool = mira == "rotina:xicara_mae" \
        and _rotina.carregando() == "xicara_mae" \
        and _rotina.estado_item("xicara_mae") == "limpo" \
        and _rotina.cafe_do_copo("xicara_mae") == ""
    # gesto antigo nao aplica: xicara na mao mirando o
    # pote/caixa recusa ensinando a ordem nova
    mira = await _rotina_mirar(Vector2(3.30, 4.85),
        Vector2(3.30, 5.68), 1.04)
    var ordem_ok: bool = mira == "rotina:pote_acucar" \
        and _prompt.text.contains("Primeiro o café")
    await _apertar_e()
    ordem_ok = ordem_ok and _rotina.cafe_do_copo("xicara_mae") == "" \
        and _rotina.carregando() == "xicara_mae"
    mira = await _rotina_mirar(Vector2(3.02, 4.85),
        Vector2(3.02, 5.68), 1.11)
    var gesto_ok: bool = mira == "rotina:caixa_cafe" \
        and _prompt.text.contains(
            "Pouse a xícara na bancada e pegue a caixa")
    await _apertar_e()
    gesto_ok = gesto_ok and _rotina.cafe_do_copo("xicara_mae") == "" \
        and _rotina.carregando() == "xicara_mae"
    _rotina.item("xicara_mae")["estado"] = "sujo"
    mira = await _rotina_mirar(Vector2(3.02, 4.85),
        Vector2(3.02, 5.68), 1.11)
    var sujo_ok: bool = mira == "rotina:caixa_cafe" \
        and _prompt.text.contains("Xícara suja")
    await _apertar_e()
    sujo_ok = sujo_ok and _rotina.cafe_do_copo("xicara_mae") == ""
    _rotina.item("xicara_mae")["estado"] = "limpo"
    # pousa a xicara na bancada (fileira da frente do trio)
    await _rotina_e(Vector2(3.14, 4.70), Vector2(3.14, 5.42),
        0.97)
    var pousou_xicara: bool = _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "bancada"
    gesto_ok = gesto_ok and pousou_xicara
    # acucar antes do cafe: pega o pote, mas despejar na
    # xicara vazia recusa ensinando; F devolve o pote
    mira = await _rotina_mirar(Vector2(3.30, 4.85),
        Vector2(3.30, 5.68), 1.04)
    ordem_ok = ordem_ok and mira == "rotina:pote_acucar" \
        and _prompt.text.contains("primeiro o café")
    await _apertar_e()
    ordem_ok = ordem_ok \
        and _rotina.carregando() == "pote_acucar"
    var pos_xicara: Vector3 = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    mira = await _rotina_mirar(Vector2(pos_xicara.x, 4.70),
        Vector2(pos_xicara.x, -pos_xicara.z), 1.03)
    ordem_ok = ordem_ok and mira == "rotina:xicara_mae" \
        and _prompt.text.contains("Primeiro o café")
    await _apertar_e()
    ordem_ok = ordem_ok and _rotina.cafe_do_copo("xicara_mae") == "" \
        and _rotina.carregando() == "pote_acucar"
    await _apertar_tecla(KEY_F)
    ordem_ok = ordem_ok and _rotina.carregando() == "" \
        and _rotina.local_item("pote_acucar") == "bancada"
    # pegar a caixa e por o cafe na xicara pousada: po na
    # xicara, caixa continua na mao, energia nao paga
    mira = await _rotina_mirar(Vector2(3.02, 4.85),
        Vector2(3.02, 5.68), 1.11)
    var cafe_ok: bool = mira == "rotina:caixa_cafe" \
        and _prompt.text.contains("pegar a caixa de café") \
        and _prompt.text.contains("pôr na xícara pousada")
    await _apertar_e()
    cafe_ok = cafe_ok and _rotina.carregando() == "caixa_cafe"
    pos_xicara = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    mira = await _rotina_mirar(Vector2(pos_xicara.x, 4.70),
        Vector2(pos_xicara.x, -pos_xicara.z), 1.03)
    cafe_ok = cafe_ok and mira == "rotina:xicara_mae" \
        and _prompt.text.contains("pôr café na xícara")
    await _apertar_e()
    cafe_ok = cafe_ok and _rotina.cafe_do_copo("xicara_mae") == "po" \
        and _rotina.carregando() == "caixa_cafe" \
        and _cafe_concluido_seq == seq_antes \
        and absf(float(_logica.mae["energia"]) - energia0) < 1.0
    await _apertar_tecla(KEY_F)
    cafe_ok = cafe_ok and _rotina.carregando() == "" \
        and _rotina.local_item("caixa_cafe") == "bancada"
    # sem acucar nao entra no micro (obrigatorio): pega a
    # xicara com cafe, tenta, pousa de volta
    pos_xicara = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    await _rotina_e(Vector2(pos_xicara.x, 4.70),
        Vector2(pos_xicara.x, -pos_xicara.z), 1.03)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    var sem_acucar_ok: bool = \
        _rotina.carregando() == "xicara_mae" \
        and not _rotina.fantasma_valido() \
        and _prompt.text.contains("açúcar")
    await _apertar_e()
    sem_acucar_ok = sem_acucar_ok \
        and _rotina.carregando() == "xicara_mae" \
        and _rotina.local_item("xicara_mae") == "mao"
    await _rotina_e(Vector2(3.14, 4.70), Vector2(3.14, 5.42),
        0.97)
    sem_acucar_ok = sem_acucar_ok \
        and _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "bancada"
    # pegar o pote e por o acucar na xicara pousada:
    # po_acucar, pote continua na mao, ainda sem pagar;
    # F devolve o pote e pega a xicara pro resto do ciclo
    mira = await _rotina_mirar(Vector2(3.30, 4.85),
        Vector2(3.30, 5.68), 1.04)
    var acucar_ok: bool = mira == "rotina:pote_acucar" \
        and _prompt.text.contains("pegar o pote de açúcar")
    await _apertar_e()
    acucar_ok = acucar_ok \
        and _rotina.carregando() == "pote_acucar"
    pos_xicara = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    mira = await _rotina_mirar(Vector2(pos_xicara.x, 4.70),
        Vector2(pos_xicara.x, -pos_xicara.z), 1.03)
    acucar_ok = acucar_ok and mira == "rotina:xicara_mae" \
        and _prompt.text.contains("pôr açúcar na xícara")
    await _apertar_e()
    acucar_ok = acucar_ok \
        and _rotina.cafe_do_copo("xicara_mae") == "po_acucar" \
        and _rotina.carregando() == "pote_acucar" \
        and _cafe_concluido_seq == seq_antes \
        and absf(float(_logica.mae["energia"]) - energia0) < 1.0
    await _apertar_tecla(KEY_F)
    pos_xicara = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    await _rotina_e(Vector2(pos_xicara.x, 4.70),
        Vector2(pos_xicara.x, -pos_xicara.z), 1.03)
    acucar_ok = acucar_ok \
        and _rotina.local_item("pote_acucar") == "bancada" \
        and _rotina.carregando() == "xicara_mae"
    # micro ocupado com comida recusa o copo: pousa o copo,
    # poe a sobra no micro, pega o copo e tenta
    await _rotina_e(Vector2(3.14, 4.70), Vector2(3.14, 5.42),
        0.97)
    var pousou: bool = _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "bancada"
    await _rotina_e(Vector2(3.00, 4.85), Vector2(3.73, 4.09),
        0.80)
    await get_tree().create_timer(0.65).timeout
    await _rotina_e(Vector2(3.05, 3.95), Vector2(4.10, 3.81),
        0.93)
    var sobra_mao: bool = _rotina.carregando() == "sobra"
    await _rotina_e(Vector2(3.10, 4.65), Vector2(4.10, 4.90),
        1.12)
    await get_tree().create_timer(0.65).timeout
    await _rotina_e(Vector2(3.30, 4.90), Vector2(4.10, 4.90),
        1.00)
    var sobra_micro: bool = sobra_mao \
        and _rotina.local_item("sobra") == "microondas"
    var pos_copo: Vector3 = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    await _rotina_e(Vector2(pos_copo.x, 4.70),
        Vector2(pos_copo.x, -pos_copo.z), 1.03)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    var ocupado_ok: bool = pousou and sobra_micro \
        and _rotina.carregando() == "xicara_mae" \
        and not _rotina.fantasma_valido() \
        and _prompt.text.contains("ocupado")
    await _apertar_e()
    ocupado_ok = ocupado_ok \
        and _rotina.carregando() == "xicara_mae" \
        and _rotina.local_item("sobra") == "microondas"
    # tira a sobra (pousa copo, pega sobra, pousa sobra,
    # pega copo) e poe o copo no micro de porta aberta
    await _rotina_e(Vector2(3.14, 4.70), Vector2(3.14, 5.42),
        0.97)
    await _rotina_e(Vector2(3.30, 4.90), Vector2(4.11, 4.98),
        1.05)
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.58),
        0.97)
    pos_copo = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    await _rotina_e(Vector2(pos_copo.x, 4.70),
        Vector2(pos_copo.x, -pos_copo.z), 1.03)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    var micro_ok: bool = _rotina.carregando() == "xicara_mae" \
        and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "microondas" \
        and _cozinha.esta_aberto(micro)
    await _apertar_e()
    micro_ok = micro_ok and _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "microondas" \
        and not _rotina.esta_cozinhando()  # porta aberta pausa
    # fecha a porta: esquenta; metade do tempo nao basta,
    # abrir pausa, fechar termina sozinho com vapor
    await _rotina_e(Vector2(3.30, 4.90), Vector2(3.75, 5.13),
        1.12)
    await get_tree().create_timer(0.65).timeout
    micro_ok = micro_ok and not _cozinha.esta_aberto(micro) \
        and _rotina.esta_cozinhando()
    _rotina.avancar_tempo(_rotina.TEMPO_CAFE_MICRO * 0.5)
    var pausa_ok: bool = _rotina.cafe_do_copo("xicara_mae") \
        == "po_acucar"
    await _rotina_e(Vector2(3.10, 4.65), Vector2(4.10, 4.90),
        1.12)
    await get_tree().create_timer(0.65).timeout
    _rotina.avancar_tempo(_rotina.TEMPO_CAFE_MICRO)
    pausa_ok = pausa_ok and _cozinha.esta_aberto(micro) \
        and _rotina.cafe_do_copo("xicara_mae") == "po_acucar"
    await _rotina_e(Vector2(3.30, 4.90), Vector2(3.75, 5.13),
        1.12)
    await get_tree().create_timer(0.65).timeout
    _rotina.avancar_tempo(_rotina.TEMPO_CAFE_MICRO * 0.5 + 0.1)
    var conteudo_copo: Dictionary = _rotina.item(
        "xicara_mae")["conteudo"]
    var pronto_ok: bool = _rotina.cafe_do_copo("xicara_mae") \
            == "pronto" \
        and (conteudo_copo["raiz"] as Node3D).visible \
        and (conteudo_copo["vapor"] as Node3D).visible \
        and _cafe_concluido_seq == seq_antes \
        and absf(float(_logica.mae["energia"]) - energia0) < 1.0
    # save do estado do copo sem duplicar
    var dados_save: Dictionary = _rotina.estado_save()
    var save_ok: bool = String(dados_save["itens"][
            "xicara_mae"].get("cafe", "")) == "pronto" \
        and String(dados_save["itens"]["caixa_cafe"].get(
            "local", "")) == "bancada" \
        and String(dados_save["itens"]["pote_acucar"].get(
            "local", "")) == "bancada"
    _rotina.item("xicara_mae")["cafe"] = ""
    _rotina.aplicar_estado_save(dados_save)
    save_ok = save_ok and _rotina.cafe_do_copo("xicara_mae") \
            == "pronto" \
        and _rotina.local_item("xicara_mae") == "microondas"
    # vice-versa: comida nao entra com o copo no micro
    await _rotina_e(Vector2(3.10, 4.65), Vector2(4.10, 4.90),
        1.12)
    await get_tree().create_timer(0.65).timeout
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.62),
        1.02)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    var vice_ok: bool = _rotina.carregando() == "sobra" \
        and not _rotina.fantasma_valido() \
        and _prompt.text.contains("ocupado")
    await _apertar_e()
    vice_ok = vice_ok and _rotina.carregando() == "sobra" \
        and _rotina.local_item("xicara_mae") == "microondas"
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.58),
        0.97)
    # abrir, pegar o copo pronto, beber com E: so agora paga
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.11, 4.98), 1.05)
    var pegar_pronto: bool = mira == "rotina:xicara_mae" \
        and _prompt.text.contains("café pronto")
    await _apertar_e()
    pegar_pronto = pegar_pronto \
        and _rotina.carregando() == "xicara_mae" \
        and _rotina.copo_pronto_na_mao()
    mira = await _rotina_mirar(Vector2(3.14, 4.70),
        Vector2(3.14, 5.35), 1.00)
    var beber_ok: bool = _prompt.text.contains("beber o café")
    await _apertar_e()
    await get_tree().create_timer(0.4).timeout
    var ganho1 := float(_logica.mae["energia"]) - energia0
    beber_ok = beber_ok and pegar_pronto \
        and _rotina.cafe_do_copo("xicara_mae") == "" \
        and _rotina.estado_item("xicara_mae") == "sujo" \
        and _rotina.carregando() == "xicara_mae" \
        and _cafe_concluido_seq == seq_antes + 1 \
        and ganho1 > 3.0 and _logica.cafe_segurando() \
        and _logica.cobranca_cafe_noite() > 0.0
    # repetido rende menos (2o copo pronto encenado, beber real)
    _logica.mae["energia"] = energia0
    _logica.mae["fome"] = 80.0
    _rotina.item("xicara_mae")["estado"] = "limpo"
    _rotina.item("xicara_mae")["cafe"] = "pronto"
    _rotina._atualizar_conteudo_copo("xicara_mae")
    await _apertar_e()
    await get_tree().create_timer(0.4).timeout
    var ganho2 := float(_logica.mae["energia"]) - energia0
    var repetido_ok: bool = ganho2 > 0.0 and ganho2 < ganho1 \
        and _rotina.estado_item("xicara_mae") == "sujo"
    # T tambem bebe (canal da logica, 3o copo encenado)
    _logica.mae["energia"] = energia0
    _logica.mae["fome"] = 80.0
    _rotina.item("xicara_mae")["estado"] = "limpo"
    _rotina.item("xicara_mae")["cafe"] = "pronto"
    _rotina._atualizar_conteudo_copo("xicara_mae")
    _logica._atualizar_prompt_logica()
    var t_ok: bool = String(_logica._acao_contextual().get(
            "tipo", "")) == "beber_cafe"
    await _apertar_tecla(KEY_T)
    t_ok = t_ok and await _esperar_condicao(
        func() -> bool:
            return _rotina.estado_item("xicara_mae") == "sujo",
        6.0)
    await get_tree().create_timer(0.4).timeout
    t_ok = t_ok and float(_logica.mae["energia"]) > energia0
    # copo sujo na pia: lavar zera e vai pro escorredor
    mira = await _rotina_mirar(Vector2(1.75, 4.90),
        Vector2(1.75, 5.55), 0.82)
    await _apertar_e()
    var lavar_ok: bool = _rotina.local_item("xicara_mae") == "pia"
    lavar_ok = lavar_ok and _logica._lavar_pratos() >= 1 \
        and _rotina.estado_item("xicara_mae") == "limpo" \
        and _rotina.cafe_do_copo("xicara_mae") == "" \
        and _rotina.local_item("xicara_mae") == "bancada"
    # panela de metal continua recusada no micro
    pos_copo = (_rotina.item("xicara_mae")["no"]
        as Node3D).global_position
    mira = await _rotina_e(Vector2(pos_copo.x, 4.90),
        Vector2(pos_copo.x, -pos_copo.z), 1.00)
    await _apertar_tecla(KEY_F)  # devolve o copo ao armario
    var devolveu_copo: bool = _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "armario_alto"
    await _rotina_e(Vector2(3.55, 4.65), Vector2(2.95, 5.24),
        0.45)
    await get_tree().create_timer(0.65).timeout
    await _rotina_e(Vector2(2.95, 4.90), Vector2(2.95, 5.59),
        0.56)
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    var metal_ok: bool = devolveu_copo \
        and _rotina.carregando() == "panela_guardada" \
        and not _rotina.fantasma_valido() \
        and _prompt.text.contains("metal")
    await _apertar_e()
    metal_ok = metal_ok \
        and _rotina.carregando() == "panela_guardada"
    await _apertar_tecla(KEY_F)  # devolve a panela
    # K44 save antigo no meio do fluxo nao quebra: xicara
    # com po pousada, copo legado com po_acucar, caixa na
    # mao e pote na pia no save voltam pro lugar do trio
    var dados_antigo: Dictionary = _rotina.estado_save()
    var itens_antigo: Dictionary = dados_antigo["itens"]
    itens_antigo["xicara_mae"]["local"] = "bancada"
    itens_antigo["xicara_mae"]["estado"] = "limpo"
    itens_antigo["xicara_mae"]["cafe"] = "po"
    itens_antigo["xicara_mae"]["pos"] = [3.14, 0.97, -5.42]
    itens_antigo["xicara_mae"]["forma_desligada"] = false
    itens_antigo["xicara_mae"]["visivel"] = true
    itens_antigo["copo_mae"]["local"] = "bancada"
    itens_antigo["copo_mae"]["estado"] = "limpo"
    itens_antigo["copo_mae"]["cafe"] = "po_acucar"
    itens_antigo["copo_mae"]["pos"] = [2.86, 0.97, -5.42]
    itens_antigo["copo_mae"]["forma_desligada"] = false
    itens_antigo["copo_mae"]["visivel"] = true
    itens_antigo["caixa_cafe"]["local"] = "mao"
    itens_antigo["caixa_cafe"]["pos"] = [0.0, 1.5, 0.0]
    itens_antigo["pote_acucar"]["local"] = "pia"
    itens_antigo["pote_acucar"]["pos"] = [1.75, 0.8, -5.55]
    _rotina.aplicar_estado_save(dados_antigo)
    var save_antigo_ok: bool = _rotina.carregando() == "" \
        and _rotina.cafe_do_copo("xicara_mae") == "po" \
        and _rotina.cafe_do_copo("copo_mae") == "po_acucar" \
        and _rotina.local_item("caixa_cafe") == "bancada" \
        and (_rotina.item("caixa_cafe")["no"] as Node3D) \
            .global_position.distance_to(
                Vector3(3.02, 0.97, -5.68)) < 0.01 \
        and _rotina.local_item("pote_acucar") == "bancada" \
        and (_rotina.item("pote_acucar")["no"] as Node3D) \
            .global_position.distance_to(
                Vector3(3.30, 0.97, -5.68)) < 0.01
    # termina o fluxo da xicara antiga: pote -> acucar nela
    mira = await _rotina_e(Vector2(3.30, 4.85),
        Vector2(3.30, 5.68), 1.04)
    save_antigo_ok = save_antigo_ok \
        and mira == "rotina:pote_acucar" \
        and _rotina.carregando() == "pote_acucar"
    mira = await _rotina_mirar(Vector2(3.14, 4.70),
        Vector2(3.14, 5.42), 1.03)
    save_antigo_ok = save_antigo_ok \
        and mira == "rotina:xicara_mae" \
        and _prompt.text.contains("pôr açúcar na xícara")
    await _apertar_e()
    save_antigo_ok = save_antigo_ok \
        and _rotina.cafe_do_copo("xicara_mae") == "po_acucar" \
        and _rotina.carregando() == "pote_acucar"
    await _apertar_tecla(KEY_F)
    # copo legado com po_acucar ainda entra no micro
    if not _cozinha.esta_aberto(micro):
        _cozinha.alternar(micro, true)
    mira = await _rotina_e(Vector2(2.86, 4.85),
        Vector2(2.86, 5.42), 1.05)
    save_antigo_ok = save_antigo_ok \
        and _rotina.carregando() == "copo_mae"
    mira = await _rotina_mirar(Vector2(3.30, 4.90),
        Vector2(4.10, 4.90), 1.00)
    save_antigo_ok = save_antigo_ok \
        and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "microondas"
    # limpa o encenado: pousa o copo, zera os cafes e
    # devolve copo/xicara ao armario p/ o resto da suite
    await _rotina_e(Vector2(2.86, 4.85), Vector2(2.86, 5.42),
        0.97)
    _rotina.item("copo_mae")["cafe"] = ""
    _rotina._atualizar_conteudo_copo("copo_mae")
    await _rotina_e(Vector2(2.86, 4.85), Vector2(2.86, 5.42),
        1.05)
    await _apertar_tecla(KEY_F)
    _rotina.item("xicara_mae")["cafe"] = ""
    _rotina._atualizar_conteudo_copo("xicara_mae")
    await _rotina_e(Vector2(3.14, 4.70), Vector2(3.14, 5.42),
        1.03)
    await _apertar_tecla(KEY_F)
    save_antigo_ok = save_antigo_ok \
        and _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "armario_alto" \
        and _rotina.local_item("copo_mae") == "armario_alto"
    # sobra de volta pra geladeira, portas fechadas
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.62),
        1.02)
    if _rotina.carregando() == "sobra":
        await _rotina_e(Vector2(3.05, 3.95),
            Vector2(4.10, 3.81), 0.93)
    for id in [alto_dir, baixo_esq, gel, micro]:
        if _cozinha.esta_aberto(id):
            _cozinha.alternar(id, true)
    # limpa divida de cafe derramado do sorteio, se houve
    for d in _logica.dividas.duplicate():
        if String(d["tipo"]) == "derramado":
            (d["no"] as Node3D).queue_free()
            _logica.dividas.erase(d)
    _logica.mae = mae_antes
    _logica.filho_nec = filho_nec_antes
    _logica.gato_nec = gato_nec_antes
    _logica.ativo = ativo_antes
    _logica.hora_min = hora_antes
    _logica.estado = estado_antes
    _logica._canal.clear()
    _logica._telefone.clear()
    _logica._escolha.clear()
    _logica._cafe_dia = cafe_dia_antes
    _logica._cafe_timer = cafe_timer_antes
    _logica._cafe_segura_ate_min = cafe_segura_antes
    _logica._cafe_ultimo_min = cafe_ultimo_antes
    _logica._cafe_seq_vista = _cafe_concluido_seq
    _filho.global_position = filho_pos
    _gato.global_position = gato_pos
    _filho.definir_ativo(filho_ativo)
    _gato.definir_ativo(gato_ativo)
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _atualizar_comodo_atual()
    _aviso_ate = 0.0
    _atualizar_mira()
    var ok: bool = trio_ok and sem_copo_ok and gesto_ok \
        and atalho_ok \
        and pegou_copo and ordem_ok and sujo_ok and cafe_ok \
        and sem_acucar_ok and acucar_ok and ocupado_ok \
        and micro_ok and pausa_ok and pronto_ok and save_ok \
        and vice_ok and beber_ok and repetido_ok and t_ok \
        and lavar_ok and metal_ok and save_antigo_ok
    print("TESTE_AJUSTE4_CAFE_COMPLETO trio=", trio_ok,
        " tris_trio=", tris_trio,
        " sem_xicara_pega_devolve=", sem_copo_ok,
        " gesto_antigo_recusa=", gesto_ok,
        " atalho_aposentado=", atalho_ok,
        " copo_armario=", pegou_copo,
        " acucar_antes_recusa=", ordem_ok,
        " copo_sujo_recusa=", sujo_ok,
        " cafe_no_copo=", cafe_ok,
        " sem_acucar_micro_recusa=", sem_acucar_ok,
        " acucar_no_copo=", acucar_ok,
        " micro_ocupado_comida=", ocupado_ok,
        " copo_no_micro=", micro_ok,
        " porta_aberta_pausa=", pausa_ok,
        " pronto_automatico_vapor=", pronto_ok,
        " save_estado_copo=", save_ok,
        " micro_ocupado_copo=", vice_ok,
        " beber_e_paga_k37=", beber_ok,
        " ganho1=", snappedf(ganho1, 0.1),
        " repetido_rende_menos=", repetido_ok,
        " ganho2=", snappedf(ganho2, 0.1),
        " beber_t=", t_ok, " lavar_zera=", lavar_ok,
        " panela_metal_recusa=", metal_ok,
        " save_antigo_k44=", save_antigo_ok, " ",
        "OK" if ok else "FALHOU")

## Ajuste 5: agua so com copo limpo e vazio na mao, e so
## na pia da cozinha. Sem copo/sujo/com cafe o prompt da
## pia ensina o que falta (T nao bebe); banheiro sem T de
## beber; lavar louca e filho urgente seguem mandando;
## depois de beber o copo continua limpo na mao.
func _testar_ajuste5() -> void:
    var filho_ativo: bool = _filho.ativo
    var gato_ativo: bool = _gato.ativo
    var filho_pos: Vector3 = _filho.global_position
    var gato_pos: Vector3 = _gato.global_position
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    _jogador.parar_animacao(false)
    var mae_antes: Dictionary = _logica.mae.duplicate()
    var filho_nec_antes: Dictionary = \
        _logica.filho_nec.duplicate()
    var gato_nec_antes: Dictionary = \
        _logica.gato_nec.duplicate()
    var ativo_antes: bool = _logica.ativo
    var hora_antes: float = _logica.hora_min
    var estado_antes: String = _logica.estado
    var evento_antes: float = _logica._evento_timer
    var respiro_antes: float = _logica._respiro_t
    var expectativas_antes: Array = \
        _logica.expectativas.duplicate()
    var dividas_antes: Array = _logica.dividas.duplicate()
    var feito_antes: Array = _logica.feito_dia.duplicate()
    var rotina_antes: Dictionary = _rotina.estado_save()
    _logica.ativo = true
    _logica.estado = "dia"
    _logica.hora_min = 600.0
    _logica._evento_timer = 9999.0
    _logica._respiro_t = 9999.0
    _logica.expectativas = []
    _logica.dividas = []
    _logica._canal.clear()
    _logica._telefone.clear()
    _logica._escolha.clear()
    _logica.mae = {"energia": 70.0, "fome": 60.0,
        "sede": 30.0, "higiene": 70.0, "banheiro": 30.0,
        "beleza": 55.0, "estresse": 10.0}
    _logica.filho_nec = {"fome": 10.0, "sede": 10.0,
        "atencao": 80.0, "tedio": 10.0, "sono": 10.0,
        "higiene": 10.0, "banheiro": 10.0}
    _logica.gato_nec = {"comida": 80.0, "agua": 100.0,
        "caixa": 0.0}
    if _rotina.carregando() != "":
        _rotina.devolver()
    _logica._lavar_pratos()  # pia nasce livre p/ o teste
    var pia_cozinha := Vector3(1.75, 0.05, -4.80)
    var olhar_pia := Vector3(1.75, 0.8, -5.55)
    # sem copo: prompt ensina, T nao bebe nem abre canal
    _jogador.ir_para(pia_cozinha, olhar_pia)
    _logica._atualizar_prompt_logica()
    var acao: Dictionary = _logica._acao_contextual()
    var sem_copo_ok: bool = _rotina.carregando() == "" \
        and String(acao.get("tipo", "")) == "info" \
        and String(acao.get("rotulo", "")).contains(
            "copo limpo") \
        and String(acao.get("rotulo", "")).contains(
            "armário alto") \
        and _logica._prompt_logica.visible \
        and _logica._prompt_logica.text.contains(
            "copo limpo")
    await _apertar_tecla(KEY_T)
    sem_copo_ok = sem_copo_ok and _logica._canal.is_empty() \
        and float(_logica.mae["sede"]) < 31.0
    # com copo limpo e vazio na cozinha: bebe 1x, valores
    # atuais (sede +45/banheiro +8), copo segue limpo na mao
    _rotina.item("copo_mae")["estado"] = "limpo"
    _rotina.item("copo_mae")["cafe"] = ""
    _rotina._atualizar_conteudo_copo("copo_mae")
    var com_copo_ok: bool = _rotina.pegar("copo_mae")
    acao = _logica._acao_contextual()
    com_copo_ok = com_copo_ok \
        and String(acao.get("tipo", "")) == "beber_agua" \
        and String(acao.get("rotulo", "")).contains("copo")
    _logica.mae["sede"] = 30.0
    _logica.mae["banheiro"] = 30.0
    await _apertar_tecla(KEY_T)
    var canal_tipo := String(_logica._canal.get("tipo", ""))
    var canal_restante := float(
        _logica._canal.get("restante", 0.0))
    await _apertar_tecla(KEY_T)  # nao reinicia nem duplica
    com_copo_ok = com_copo_ok and canal_tipo == "beber_agua" \
        and String(_logica._canal.get("tipo", "")) \
            == "beber_agua" \
        and float(_logica._canal.get("restante", 99.0)) \
            <= canal_restante
    com_copo_ok = com_copo_ok and await _esperar_condicao(
        func() -> bool:
            return float(_logica.mae["sede"]) > 70.0, 6.0)
    var sede_depois := float(_logica.mae["sede"])
    await get_tree().create_timer(0.5).timeout
    com_copo_ok = com_copo_ok \
        and float(_logica.mae["sede"]) < sede_depois + 1.0 \
        and float(_logica.mae["banheiro"]) > 36.0 \
        and _rotina.carregando() == "copo_mae" \
        and _rotina.estado_item("copo_mae") == "limpo" \
        and _rotina.cafe_do_copo("copo_mae") == ""
    # banheiro: mesmo com copo limpo, nenhum T de beber
    _logica.mae["sede"] = 30.0
    _jogador.ir_para(Vector3(5.70, 0.05, -0.90),
        Vector3(6.10, 0.8, -0.75))
    _logica._atualizar_prompt_logica()
    acao = _logica._acao_contextual()
    var banheiro_ok: bool = \
        String(acao.get("tipo", "")) != "beber_agua" \
        and not String(acao.get("rotulo", "")).contains(
            "beber água") \
        and not _logica._prompt_logica.text.contains(
            "beber água")
    await _apertar_tecla(KEY_T)
    banheiro_ok = banheiro_ok \
        and String(_logica._canal.get("tipo", "")) \
            != "beber_agua" \
        and float(_logica.mae["sede"]) < 31.0
    _logica._canal.clear()
    # copo sujo e copo com cafe (po/pronto) recusam na pia
    _jogador.ir_para(pia_cozinha, olhar_pia)
    _logica.mae["sede"] = 30.0
    _rotina.item("copo_mae")["estado"] = "sujo"
    _rotina._atualizar_conteudo_copo("copo_mae")
    acao = _logica._acao_contextual()
    var sujo_ok: bool = String(acao.get("tipo", "")) \
            == "info" \
        and String(acao.get("rotulo", "")).contains(
            "Copo sujo")
    await _apertar_tecla(KEY_T)
    sujo_ok = sujo_ok and _logica._canal.is_empty() \
        and float(_logica.mae["sede"]) < 31.0
    _rotina.item("copo_mae")["estado"] = "limpo"
    _rotina.item("copo_mae")["cafe"] = "po"
    _rotina._atualizar_conteudo_copo("copo_mae")
    acao = _logica._acao_contextual()
    var cafe_ok: bool = String(acao.get("tipo", "")) \
            == "info" \
        and String(acao.get("rotulo", "")).contains(
            "com café")
    await _apertar_tecla(KEY_T)
    cafe_ok = cafe_ok and _logica._canal.is_empty() \
        and float(_logica.mae["sede"]) < 31.0
    _rotina.item("copo_mae")["cafe"] = "pronto"
    _rotina._atualizar_conteudo_copo("copo_mae")
    acao = _logica._acao_contextual()
    cafe_ok = cafe_ok \
        and String(acao.get("tipo", "")) == "beber_cafe"
    _rotina.item("copo_mae")["cafe"] = ""
    _rotina._atualizar_conteudo_copo("copo_mae")
    # garrafa da geladeira nao substitui o copo (intacta)
    _rotina.devolver()
    var garrafa_ok: bool = _rotina.tem_item("garrafa_agua") \
        and _rotina.pegar("garrafa_agua")
    acao = _logica._acao_contextual()
    garrafa_ok = garrafa_ok \
        and String(acao.get("tipo", "")) == "info" \
        and String(acao.get("rotulo", "")).contains(
            "copo limpo")
    _rotina.devolver()
    # lavar louca na pia manda no T mesmo com copo na mao;
    # depois de lavar, o beber volta a ser a acao da pia
    _rotina.item("prato_mae")["estado"] = "sujo"
    _rotina.colocar_em("prato_mae", "pia",
        Vector3(1.75, 0.80, -5.55))
    var lavar_ok: bool = _rotina.pegar("copo_mae")
    acao = _logica._acao_contextual()
    lavar_ok = lavar_ok \
        and String(acao.get("tipo", "")) == "lavar_pratos"
    await _apertar_tecla(KEY_T)
    lavar_ok = lavar_ok \
        and String(_logica._canal.get("tipo", "")) \
            == "lavar_pratos"
    lavar_ok = lavar_ok and await _esperar_condicao(
        func() -> bool:
            return _logica._pratos_sujos_na_pia() == 0, 12.0)
    acao = _logica._acao_contextual()
    lavar_ok = lavar_ok \
        and String(acao.get("tipo", "")) == "beber_agua" \
        and _rotina.carregando() == "copo_mae"
    # filho urgente (pedindo agua) continua prioridade
    _logica.filho_nec["sede"] = 55.0
    _logica.disparar_evento("filho_pede_agua")
    _filho.ir_para_ponto(Vector2(2.45, 4.85),
        Vector2(1.75, 5.55))
    acao = _logica._acao_contextual()
    var filho_ok: bool = \
        String(acao.get("tipo", "")) == "atender_filho" \
        and String(acao.get("rotulo", "")).contains(
            "pede água")
    # restaura tudo (o teste roda no meio da suite)
    _rotina.aplicar_estado_save(rotina_antes)
    _logica.mae = mae_antes
    _logica.filho_nec = filho_nec_antes
    _logica.gato_nec = gato_nec_antes
    _logica.ativo = ativo_antes
    _logica.hora_min = hora_antes
    _logica.estado = estado_antes
    _logica._evento_timer = evento_antes
    _logica._respiro_t = respiro_antes
    _logica.expectativas = expectativas_antes
    _logica.dividas = dividas_antes
    _logica.feito_dia = feito_antes
    _logica._canal.clear()
    _logica._telefone.clear()
    _logica._escolha.clear()
    _filho.global_position = filho_pos
    _gato.global_position = gato_pos
    _filho.definir_ativo(filho_ativo)
    _gato.definir_ativo(gato_ativo)
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _atualizar_comodo_atual()
    _aviso_ate = 0.0
    _atualizar_mira()
    var ok: bool = sem_copo_ok and com_copo_ok \
        and banheiro_ok and sujo_ok and cafe_ok \
        and garrafa_ok and lavar_ok and filho_ok
    print("TESTE_AJUSTE5_AGUA_COM_COPO sem_copo_ensina=",
        sem_copo_ok, " com_copo_cozinha_bebe_1x=",
        com_copo_ok, " sede_apos=", snappedf(sede_depois, 0.1),
        " banheiro_nao_bebe=", banheiro_ok,
        " copo_sujo_recusa=", sujo_ok,
        " copo_com_cafe_recusa=", cafe_ok,
        " garrafa_nao_substitui=", garrafa_ok,
        " lavar_manda=", lavar_ok,
        " filho_urgente_manda=", filho_ok, " ",
        "OK" if ok else "FALHOU")

## Audio (sons do Lukas 2026-12-26 + 2026-12-28):
## K46: snap de mira + fantasma verde/vermelho no pegar/
## pousar. Mira ao lado do item pequeno pega pelo snap (E
## real), longe nao pega, parede e armario fechado nao
## vazam, fantasma invalido le vermelho no ponto de mira
## e o ima do escorredor pousa no ponto natural. Criterio
## final segue sendo o teste com as filhas.
func _testar_k46_snap() -> void:
    if _rotina.carregando() != "":
        _rotina.devolver()
    if _casa.carregando() != "":
        _casa.devolver()
    _jogador.definir_visao(false, true)
    _rotina.colocar_em("xicara_mae", "bancada",
        Vector3(2.60, 0.97, -5.60))
    _rotina.colocar_em("copo_mae", "bancada",
        Vector3(2.95, 0.97, -5.60))
    # longe: mesmo desvio de mira, fora do alcance nao pega
    _jogador.ir_para(Vector3(2.60, 0.05, -1.20),
        Vector3(2.70, 1.00, -5.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var longe_ok: bool = _mirada != "rotina:xicara_mae"
    # parede: divisoria entre ela e a xicara, dentro do
    # alcance no papel -- nao mira nem pega atraves
    _jogador.ir_para(Vector3(4.90, 0.05, -4.90),
        Vector3(2.60, 1.00, -5.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var parede_ok: bool = _mirada != "rotina:xicara_mae"
    # snap: mirando 10 cm ao lado da xicara (raio exato
    # erra o cilindro r=0,06), o alvo e ela, verde, e o
    # E real pega
    _jogador.ir_para(Vector3(2.60, 0.05, -4.55),
        Vector3(2.70, 1.00, -5.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var snap_ok: bool = _mirada == "rotina:xicara_mae" \
        and _mirada_via_snap and _destaque_estado == 1 \
        and _mira_label.text == "+" \
        and _prompt.text.contains("pegar")
    await _apertar_tecla(KEY_E)
    snap_ok = snap_ok \
        and _rotina.carregando() == "xicara_mae"
    # fantasma vermelho: mirando o chao da sala, nao cabe
    _jogador.ir_para(Vector3(2.30, 0.05, -1.80),
        Vector3(2.30, 0.0, -2.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _rotina.atualizar_fantasma()
    _atualizar_mira()
    var vermelho_ok: bool = not _rotina.fantasma_valido() \
        and _mira_label.text == "+" \
        and _mira_label.get_theme_color("font_color").r \
            > _mira_label.get_theme_color("font_color").g
    # ima do escorredor: mirando perto, fantasma encaixa
    # no ponto natural verde e o E pousa ali
    _jogador.ir_para(Vector3(2.30, 0.05, -4.70),
        Vector3(2.30, 0.97, -5.55))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _rotina.atualizar_fantasma()
    _atualizar_mira()
    var no_xicara: Node3D = _rotina.item("xicara_mae")["no"]
    var ima_ok: bool = _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "bancada" \
        and no_xicara.global_position.distance_to(
            Vector3(2.18, 0.97, -5.62)) < 0.02
    await _apertar_tecla(KEY_E)
    ima_ok = ima_ok and _rotina.carregando() == "" \
        and _rotina.local_item("xicara_mae") == "bancada"
    # armario alto fechado: prato guardado nao e alvo
    if _rotina.local_item("prato_mae") != "armario_alto":
        for porta in ["armario_alto:Pivo_Porta_Esquerda",
                "armario_alto:Pivo_Porta_Direita"]:
            if not _cozinha.esta_aberto(porta):
                _cozinha.alternar(porta, true)
        if _rotina.pegar("prato_mae"):
            _rotina.devolver()
    for porta in ["armario_alto:Pivo_Porta_Esquerda",
            "armario_alto:Pivo_Porta_Direita"]:
        if _cozinha.esta_aberto(porta):
            _cozinha.alternar(porta, true)
    var no_prato: Node3D = _rotina.item("prato_mae")["no"]
    _jogador.ir_para(Vector3(no_prato.global_position.x,
        0.05, -4.70), no_prato.global_position
        + Vector3(0.0, 0.03, 0.0))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var fechado_ok: bool = _mirada != "rotina:prato_mae"
    # objeto da mesa de centro: snap no controle + E pega,
    # F devolve (mesmo alvo do touch)
    var no_controle: Node3D = _casa.objeto_no("controle_sala")
    var alvo_controle: Vector3 = no_controle.global_position
    _jogador.ir_para(alvo_controle + Vector3(0.0, 0.05, 0.85),
        alvo_controle + Vector3(0.12, 0.03, 0.0))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var controle_ok: bool = \
        _mirada == "objeto:controle_sala"
    await _apertar_tecla(KEY_E)
    controle_ok = controle_ok \
        and _casa.carregando() == "controle_sala"
    await _apertar_tecla(KEY_F)
    controle_ok = controle_ok and _casa.carregando() == ""
    print("TESTE_K46_SNAP snap=", snap_ok, " longe=", longe_ok,
        " parede=", parede_ok, " fechado=", fechado_ok,
        " vermelho=", vermelho_ok, " ima=", ima_ok,
        " controle=", controle_ok, " ",
        "OK" if snap_ok and longe_ok and parede_ok \
            and fechado_ok and vermelho_ok and ima_ok \
            and controle_ok else "FALHOU")
    _jogador.ir_para(Vector3(-2.70, 0.15, -1.05),
        Vector3(0.10, 1.05, -1.05))

## Distancia de selecao menor + braco em 1a pessoa
## (Lukas, 2026-12-29). Check isolado --teste-distancia-braco:
## pegar exige estar perto (longe nao mira nem pelo snap),
## TV do sofa so com o controle na mao, prompts T de
## lavar/banho nao acendem da sala perto da TV (raio proprio
## do historia_banho_foto_roupa, controle positivo junto da
## cesta/box) e o braco aparece em 1a segurando/gesticulando
## com a cabeca encolhida, some sem operacao e o V no meio
## do gesto nao da pop (cabeca volta em 3a, encolhe em 1a).
func _testar_distancia_braco() -> void:
    _montar_layout_video()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    if _rotina.carregando() != "":
        _rotina.devolver()
    if _casa.carregando() != "":
        _casa.devolver()
    _jogador.definir_visao(false, true)
    _jogador.parar_animacao(false)
    # --- pegar perto x longe (xicara na bancada) ---
    _rotina.colocar_em("xicara_mae", "bancada",
        Vector3(2.60, 0.97, -5.60))
    _jogador.ir_para(Vector3(2.60, 0.05, -3.30),
        Vector3(2.60, 1.00, -5.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var longe_ok: bool = _mirada != "rotina:xicara_mae" \
        and not _prompt.text.contains("pegar")
    _jogador.ir_para(Vector3(2.60, 0.05, -4.55),
        Vector3(2.70, 1.00, -5.60))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var perto_ok: bool = _mirada == "rotina:xicara_mae" \
        and _prompt.text.contains("pegar")
    # --- TV do sofa: sem controle longe nao mira; com o
    # controle na mao o remoto alcanca (B6) ---
    _jogador.ir_para(B(1.35, 1.48, 0.05), B(4.08, 1.55, 1.16))
    await get_tree().physics_frame
    await get_tree().physics_frame
    _atualizar_mira()
    var tv_sem_ok: bool = _mirada != "casa:sala_tv"
    var pegou_controle: bool = _casa.pegar("controle_sala")
    await get_tree().physics_frame
    _atualizar_mira()
    var tv_com_ok: bool = pegou_controle \
        and _mirada == "casa:sala_tv" \
        and _prompt.text.contains("TV")
    if _casa.carregando() != "":
        _casa.devolver()
    # --- lavar roupa / banho: da sala perto da TV nao
    # acende; junto da cesta/box acende (controle positivo).
    # O raio e do historia_banho_foto_roupa.acao_ritual
    # (1.35/1.45 m), nao da selecao -- este check prova o
    # comportamento de ponta a ponta sem editar aquele dono.
    var ritual = _logica._ritual_noite
    var hora_antes: float = _logica.hora_min
    var sujas_antes: Array = ritual._sujas_mae.duplicate()
    var banho_antes: bool = ritual._banho_hoje
    ritual._sujas_mae = [0]
    ritual._banho_hoje = false
    _logica.hora_min = 1100.0  # 18:20, ritual do banho aberto
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(6.05, 2.65),
        Vector2(5.50, 2.65))
    _jogador.ir_para(B(3.85, 1.55, 0.05), B(4.08, 1.55, 1.16))
    await get_tree().physics_frame
    await get_tree().physics_frame
    var tipo_sala: String = String(
        _logica._acao_contextual().get("tipo", ""))
    var sala_ok: bool = tipo_sala not in ["lavar_roupa",
        "banho_filho"]
    _jogador.ir_para(Vector3(6.05, 0.05, -1.85),
        Vector3(6.05, 0.80, -2.65))
    await get_tree().physics_frame
    await get_tree().physics_frame
    var tipo_box: String = String(
        _logica._acao_contextual().get("tipo", ""))
    var box_ok: bool = tipo_box == "banho_filho"
    _logica.hora_min = 600.0  # manha: banho nao manda
    ritual._banho_hoje = true
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _jogador.ir_para(Vector3(6.55, 0.05, -1.50),
        Vector3(7.02, 0.40, -1.50))
    await get_tree().physics_frame
    await get_tree().physics_frame
    var tipo_cesta: String = String(
        _logica._acao_contextual().get("tipo", ""))
    var cesta_ok: bool = tipo_cesta == "lavar_roupa"
    ritual._sujas_mae = sujas_antes
    ritual._banho_hoje = banho_antes
    _logica.hora_min = hora_antes
    # --- braco em 1a: sem operacao some; segurando aparece
    # com a cabeca encolhida; V no meio nao da pop ---
    _jogador.ir_para(Vector3(2.60, 0.05, -4.55),
        Vector3(2.60, 0.97, -5.60))
    _jogador.parar_animacao(false)
    _jogador.definir_pose_bracos(&"")
    await get_tree().create_timer(0.8).timeout
    var modelo: Node3D = _jogador.get_node("Modelo")
    var sem_op_visivel: bool = modelo.visible
    var sem_op_cabeca: float = _jogador.cabeca_escala_atual()
    var sem_op_pose: String = String(
        _jogador.pose_bracos_estado().get("pose", ""))
    var sem_op_debug: String = "acao=%s contexto=%s peso=%.3f" % [
        _jogador.animacao_atual(), _jogador._pose_do_contexto(),
        float(_jogador.pose_bracos_estado().get("peso", 0.0))]
    var sem_op_ok: bool = not sem_op_visivel \
        and sem_op_cabeca > 0.9
    _jogador.definir_pose_bracos(&"segurar_duas_maos")
    await get_tree().create_timer(0.8).timeout
    var mao: Vector3 = _jogador.pose_bracos_estado().get(
        "mao_direita", Vector3.ZERO)
    var segurando_ok: bool = modelo.visible \
        and _jogador.bracos_primeira_pessoa_ativos() \
        and _jogador.cabeca_escala_atual() < 0.05 \
        and mao.z > 0.15
    _jogador.definir_visao(true)  # V no meio do gesto
    await get_tree().create_timer(1.2).timeout
    var terceira_ok: bool = modelo.visible \
        and _jogador.cabeca_escala_atual() > 0.9
    _jogador.definir_visao(false)
    await get_tree().create_timer(1.2).timeout
    var volta_ok: bool = modelo.visible \
        and _jogador.bracos_primeira_pessoa_ativos() \
        and _jogador.cabeca_escala_atual() < 0.05
    _jogador.definir_pose_bracos(&"")
    await get_tree().create_timer(0.8).timeout
    var soltou_ok: bool = not modelo.visible \
        and _jogador.cabeca_escala_atual() > 0.9
    # --- item carregado na mao em 1a: braco + prop visiveis ---
    var pegou_item: bool = _casa.pegar("controle_sala")
    await get_tree().create_timer(0.8).timeout
    var props: Dictionary = _jogador.get_node("PropsMao") \
        .estado_props()
    var item_mao_ok: bool = pegou_item and modelo.visible \
        and _jogador.bracos_primeira_pessoa_ativos() \
        and bool(props.get("controle_visivel", false))
    if _casa.carregando() != "":
        _casa.devolver()
    await get_tree().create_timer(0.8).timeout
    # --- celular: em 1a o painel HUD e o celular (desenho, sem
    # braco duplicado); em 3a a pose segurar_celular aparece ---
    _fase_a.definir_celular_visivel(true)
    var espera_cel := 0.0
    while modelo.visible and espera_cel < 2.5:
        await get_tree().create_timer(0.1).timeout
        espera_cel += 0.1
    var celular_1a_ok: bool = _fase_a.celular_visivel() \
        and not modelo.visible
    _jogador.definir_visao(true, true)
    await get_tree().create_timer(0.8).timeout
    var celular_3a_ok: bool = modelo.visible \
        and String(_jogador.pose_bracos_estado().get(
            "pose", "")) == "segurar_celular"
    _fase_a.definir_celular_visivel(false)
    _jogador.definir_visao(false, true)
    await get_tree().create_timer(0.5).timeout
    # --- caminhada sem operacao em 1a: modelo oculto (desenho:
    # corpo/cabeca tampando a mira nao entra; braco so operando)
    _jogador.ir_para(B(5.00, 0.80, 0.05), B(5.00, 3.00, 1.0))
    Input.action_press("mover_frente")
    await get_tree().create_timer(0.7).timeout
    var espera_caminhada := 0.0
    while modelo.visible and espera_caminhada < 2.5:
        await get_tree().create_timer(0.1).timeout
        espera_caminhada += 0.1
    var caminhada_ok: bool = not modelo.visible \
        and Vector2(_jogador.velocity.x,
            _jogador.velocity.z).length() > 0.3
    var caminhada_debug: String = \
        "visivel=%s acao=%s contexto=%s pose=%s peso=%.3f vel=%.2f congelado=%s inv_aberto=%s cam_livre=%s modal=%s pos=%s" % [
            modelo.visible, _jogador.animacao_atual(),
            _jogador._pose_do_contexto(),
            _jogador.pose_bracos_estado().get("pose", ""),
            float(_jogador.pose_bracos_estado().get(
                "peso", 0.0)),
            Vector2(_jogador.velocity.x,
                _jogador.velocity.z).length(),
            _jogador.congelado_modal,
            _jogador.inventario_aberto, _cam_livre,
            _modal_aberto(), _jogador.global_position]
    Input.action_release("mover_frente")
    _jogador.velocity = Vector3.ZERO
    # --- camera 3a encostada na parede oeste girando: colisao
    # final (offset lateral incluso) nao atravessa a parede ---
    _jogador.definir_visao(true, true)
    _jogador.ir_para(B(0.55, 3.00, 0.05), B(4.00, 3.00, 1.2))
    var giro_ok := true
    var giro_min_x := INF
    for passo in 24:
        _jogador._yaw = passo * TAU / 24.0
        _jogador.rotation.y = _jogador._yaw
        await get_tree().physics_frame
        await get_tree().physics_frame
        giro_min_x = minf(giro_min_x,
            _camera.global_position.x)
        if _camera.global_position.x < 0.02:
            giro_ok = false
    _jogador.definir_visao(false, true)
    # --- animacoes novas do Lukas: biblioteca, dancas tocam em
    # loop, sentado_idle sem operacao, digitar trabalhando ---
    var lista_anims: PackedStringArray = \
        _jogador.lista_animacoes()
    var anims_ok: bool = lista_anims.size() == 39 \
        and lista_anims.has("danca_belly") \
        and lista_anims.has("danca_silly") \
        and lista_anims.has("sentado_idle") \
        and lista_anims.has("digitar") \
        and lista_anims.has("queda_colapso") \
        and lista_anims.has("abrir_coisas")
    var danca_ok: bool = _jogador.tocar_animacao(
            &"danca_belly") \
        and _jogador.animacao_atual() == &"danca_belly"
    await get_tree().create_timer(0.4).timeout
    danca_ok = danca_ok and _jogador.tocar_animacao(
            &"danca_silly") \
        and _jogador.animacao_atual() == &"danca_silly"
    _jogador.parar_animacao(false)
    await get_tree().create_timer(0.5).timeout
    var abrir_ok: bool = _jogador.tocar_abrir_coisas() \
        and _jogador.animacao_atual() == &"abrir_coisas"
    _jogador.parar_animacao(false)
    await get_tree().create_timer(0.5).timeout
    var sentou_idle: bool = _sentar("sofa")
    await get_tree().create_timer(2.6).timeout
    var sentado_ok: bool = sentou_idle \
        and _jogador.animacao_atual() == &"sentar" \
        and _jogador.animacao_clip_atual() == &"sentado_idle"
    _levantar()
    var espera := 0.0
    while _sentado_em != "" and espera < 5.0:
        await get_tree().create_timer(0.1).timeout
        espera += 0.1
    _jogador.ir_para(B(8.65, 1.05, 0.0), B(8.65, 0.42, 1.0))
    if not _casa.esta_ligado("escritorio_pc"):
        _casa.alternar("escritorio_pc")
    var trabalhou: bool = _casa.trabalhar()
    await get_tree().create_timer(2.6).timeout
    var digitar_ok: bool = trabalhou and _casa.trabalhando() \
        and _sentado_em == "cadeira_escritorio" \
        and _jogador.animacao_clip_atual() == &"digitar"
    _casa.encerrar_trabalho()
    await get_tree().create_timer(0.4).timeout
    digitar_ok = digitar_ok \
        and _jogador.animacao_clip_atual() == &"sentado_idle"
    _levantar()
    espera = 0.0
    while _sentado_em != "" and espera < 5.0:
        await get_tree().create_timer(0.1).timeout
        espera += 0.1
    if _casa.menu_pc_aberto() or _casa.esta_ligado(
            "escritorio_pc"):
        _casa.sair_pc()
    print("TESTE_DISTANCIA_BRACO alcance=", ALCANCE,
        " pesada=", ALCANCE_PESADA,
        " arrumar=", ALCANCE_ARRUMAR,
        " longe_nao_pega=", longe_ok,
        " perto_pega=", perto_ok,
        " tv_sem_controle=", tv_sem_ok,
        " tv_com_controle=", tv_com_ok,
        " sala_sem_lavar_banho=", sala_ok,
        " tipo_sala=", tipo_sala,
        " box_banho=", box_ok, " cesta_lavar=", cesta_ok,
        " sem_operacao_oculto=", sem_op_ok,
        " modelo_visivel_sem_op=", sem_op_visivel,
        " cabeca_sem_op=", snappedf(sem_op_cabeca, 0.001),
        " pose_sem_op=", sem_op_pose, " ", sem_op_debug,
        " segurando_braco=", segurando_ok,
        " mao_direita=", mao,
        " v_terceira_cabeca=", terceira_ok,
        " v_volta_primeira=", volta_ok,
        " soltou_some=", soltou_ok,
        " item_na_mao_1a=", item_mao_ok,
        " celular_hud_1a=", celular_1a_ok,
        " celular_pose_3a=", celular_3a_ok,
        " caminhada_oculto=", caminhada_ok,
        " caminhada_debug=", caminhada_debug,
        " giro_parede_3a=", giro_ok,
        " giro_min_x=", snappedf(giro_min_x, 0.001),
        " anims_39=", anims_ok, " dancas=", danca_ok,
        " abrir_coisas=", abrir_ok,
        " sentado_idle=", sentado_ok, " digitar=", digitar_ok,
        " ",
        "OK" if longe_ok and perto_ok and tv_sem_ok \
            and tv_com_ok and sala_ok and box_ok \
            and cesta_ok and sem_op_ok and segurando_ok \
            and terceira_ok and volta_ok and soltou_ok \
            and item_mao_ok and celular_1a_ok \
            and celular_3a_ok and caminhada_ok and giro_ok \
            and anims_ok and danca_ok and abrir_ok \
            and sentado_ok and digitar_ok
            else "FALHOU")
    _filho.definir_ativo(true)
    _gato.definir_ativo(true)
    _jogador.ir_para(Vector3(-2.70, 0.15, -1.05),
        Vector3(0.10, 1.05, -1.05))


## K45: maos em 3a pessoa (gesto sobre IK) + receitas com a
## mao. Receita completa de verdade (mira/E reais): legumes
## + ovos na panela da bancada = omelete (preferida dele),
## gesto de despejar a cada ingrediente, mexer ao por no
## fogo, servir com as duas maos, filho termina e conta
## atencao K17 1x/dia. Falha suave (mistura da casa),
## domingo do K8 (panelada) e save antigo sem receita.
## Restaura rotina/logica p/ o resto da suite.
func _testar_k45_receitas() -> void:
    var filho_ativo: bool = _filho.ativo
    var gato_ativo: bool = _gato.ativo
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    _jogador.parar_animacao(false)
    if _rotina.carregando() != "":
        _rotina.devolver()
    # snapshots p/ restaurar (rotina inteira + logica mexida)
    var rotina_antes: Dictionary = _rotina.estado_save()
    var dia_antes: int = _logica.dia
    var ativo_antes: bool = _logica.ativo
    var filho_nec_antes: Dictionary = \
        _logica.filho_nec.duplicate()
    var mae_antes: Dictionary = _logica.mae.duplicate()
    var gato_nec_antes: Dictionary = \
        _logica.gato_nec.duplicate()
    var atencao_antes: float = _logica._atencao_dada_dia
    var entorno_antes: float = _logica._atencao_entorno_dia
    var hora_antes: float = _logica.hora_min
    var estado_antes: String = _logica.estado
    # logica ligada com necessidades cheias (molde ajuste4:
    # mae vazia na suite fazia o _process dela gritar)
    _logica.ativo = true
    _logica.estado = "dia"
    _logica.hora_min = 600.0  # manha: sem soneca/pedido
    _logica.mae = {"energia": 70.0, "fome": 60.0,
        "sede": 50.0, "higiene": 70.0, "banheiro": 30.0,
        "beleza": 55.0, "estresse": 10.0}
    _logica.filho_nec = {"fome": 60.0, "sede": 40.0,
        "atencao": 50.0, "tedio": 30.0, "sono": 20.0,
        "higiene": 30.0, "banheiro": 30.0}
    _logica.gato_nec = {"comida": 80.0, "agua": 100.0,
        "caixa": 0.0}
    _logica.dia = 1  # segunda: panelada ainda nao e domingo
    _rotina._preferida_dia = 0
    # receita pura: casamento, dica e falha suave
    var pura_ok: bool = String(_rotina.receita_de(
            ["legume", "ovo"]).get("id", "")) == "omelete" \
        and String(_rotina.receita_de(
            ["ovo", "legume", "tempero_porta"]).get(
                "id", "")) == "omelete" \
        and String(_rotina.receita_de(
            ["proteina", "legume", "ovo"]).get("id", "")) \
            == "panelada_domingo" \
        and _rotina.receita_de(["ovo", "molho"]).is_empty() \
        and _rotina.nome_prato_de(["ovo", "molho"]) \
            == "mistura da casa" \
        and _rotina.dica_receita(["ovo"]).contains(
            "omelete de legumes pede legumes") \
        and _rotina.nome_prato_de(
            ["proteina", "legume", "ovo"]).contains(
                "mexido completo")
    _logica.dia = 7  # domingo do K8
    var domingo_ok: bool = _rotina.nome_prato_de(
            ["proteina", "legume", "ovo"]).contains(
                "panelada de domingo") \
        and _rotina.dica_receita(
            ["proteina", "legume", "ovo"]).contains(
                "janta de domingo")
    _logica.dia = 1
    # encena: panela na bancada, pratos na mesa
    _rotina.colocar_em("panela_guardada", "bancada",
        Vector3(2.70, 0.97, -5.58))
    var mesa: Node3D = _pecas["mesa_jantar"]["no"]
    for prato_id in ["prato_mae", "prato_filho"]:
        _rotina.item(prato_id)["estado"] = "limpo"
        _rotina.item(prato_id)["receita"] = ""
        _rotina.item(prato_id)["prato_nome"] = ""
        _rotina.colocar_em(prato_id, "mesa",
            mesa.global_transform
            * _rotina.LUGARES[prato_id])
    # legumes na mao -> E mirando a panela (gesto despejar)
    var pegou_legume: bool = _rotina.pegar("legume")
    var mira := await _rotina_mirar(Vector2(2.70, 4.85),
        Vector2(2.70, 5.58), 1.05)
    var prompt_ok: bool = mira == "rotina:panela_guardada" \
        and _prompt.text.contains("omelete")
    await _apertar_e()
    var gesto_ok: bool = pegou_legume and prompt_ok \
        and _rotina._conteudos_panela() == ["legume"] \
        and String(_jogador.pose_bracos_estado().get(
            "pose", "")) == "despejar_cozinha"
    # ovos completam a omelete (prompt nomeia a preferida)
    var pegou_ovo: bool = _rotina.pegar("ovo")
    mira = await _rotina_mirar(Vector2(2.70, 4.85),
        Vector2(2.70, 5.58), 1.05)
    prompt_ok = mira == "rotina:panela_guardada" \
        and _prompt.text.contains("isso é omelete") \
        and _prompt.text.contains("preferida")
    await _apertar_e()
    gesto_ok = gesto_ok and pegou_ovo and prompt_ok \
        and _rotina._conteudos_panela().size() == 2
    # panela no fogo: gesto de mexer + pronta nomeada
    var no_fogo: bool = _rotina.colocar_em(
        "panela_guardada", "fogao", Vector3(1.20, 0.90, -5.41))
    gesto_ok = gesto_ok and no_fogo \
        and String(_jogador.pose_bracos_estado().get(
            "pose", "")) == "mexer_panela"
    _rotina.avancar_tempo(26.0)
    var pronta_ok: bool = _rotina.estado_item(
            "panela_guardada") == "pronta" \
        and _rotina.prompt_item("panela_guardada").contains(
            "omelete de legumes")
    # servir no prato do filho com mira/E (gesto servir)
    await _rotina_e(Vector2(1.05, 4.68), Vector2(1.20, 5.41),
        0.98)
    mira = await _rotina_mirar(Vector2(2.10, 3.50),
        Vector2(2.48, 3.91), 0.85)
    prompt_ok = mira == "rotina:prato_filho" \
        and _prompt.text.contains("servir omelete")
    await _apertar_e()
    var servir_ok: bool = prompt_ok \
        and _rotina.estado_item("prato_filho") == "pronta" \
        and String(_rotina.item("prato_filho").get(
            "receita", "")) == "omelete" \
        and String(_jogador.pose_bracos_estado().get(
            "pose", "")) == "servir_cozinha"
    if _rotina.carregando() != "":
        _rotina.devolver()
    # filho sentado termina a preferida: atencao K17 sobe
    var saldo_antes: float = _logica.saldo_atencao_dia()
    _filho.sentado_em = _rotina.CADEIRA_FILHO
    _rotina.item("prato_filho")["progresso"] = 0.99
    _rotina._processar_comer(0.2)
    var preferida_ok: bool = _rotina.estado_item(
            "prato_filho") == "sujo" \
        and _logica.saldo_atencao_dia() \
            >= saldo_antes + 12.0 \
        and _rotina._preferida_dia == 1
    # de novo no mesmo dia nao farmar atencao
    var saldo_depois: float = _logica.saldo_atencao_dia()
    _rotina.item("prato_filho")["estado"] = "pronta"
    _rotina.item("prato_filho")["progresso"] = 0.99
    _rotina._processar_comer(0.2)
    preferida_ok = preferida_ok \
        and absf(_logica.saldo_atencao_dia()
            - saldo_depois) < 0.01
    _filho.sentado_em = ""
    # save: receita persiste; save antigo sem as chaves abre
    var dados: Dictionary = _rotina.estado_save()
    var save_ok: bool = String(dados["itens"][
            "prato_filho"].get("receita", "")) == "omelete" \
        and int(dados.get("preferida_dia", 0)) == 1
    var antigo: Dictionary = dados.duplicate(true)
    antigo.erase("preferida_dia")
    for id in antigo["itens"]:
        antigo["itens"][id].erase("receita")
        antigo["itens"][id].erase("prato_nome")
    _rotina.aplicar_estado_save(antigo)
    save_ok = save_ok and String(_rotina.item(
        "prato_filho").get("receita", "?")) == ""
    # restaura tudo p/ o resto da suite
    _rotina.aplicar_estado_save(rotina_antes)
    _logica.dia = dia_antes
    _logica.ativo = ativo_antes
    _logica.hora_min = hora_antes
    _logica.estado = estado_antes
    _logica.filho_nec = filho_nec_antes
    _logica.mae = mae_antes
    _logica.gato_nec = gato_nec_antes
    _logica._atencao_dada_dia = atencao_antes
    _logica._atencao_entorno_dia = entorno_antes
    _filho.definir_ativo(filho_ativo)
    _gato.definir_ativo(gato_ativo)
    var ok: bool = pura_ok and domingo_ok and gesto_ok \
        and pronta_ok and servir_ok and preferida_ok \
        and save_ok
    print("TESTE_K45_RECEITAS pura=", pura_ok,
        " domingo=", domingo_ok, " gesto=", gesto_ok,
        " pronta=", pronta_ok, " servir=", servir_ok,
        " preferida_atencao=", preferida_ok,
        " save=", save_ok, " ",
        "OK" if ok else "FALHOU")
    _jogador.ir_para(Vector3(-2.70, 0.15, -1.05),
        Vector3(0.10, 1.05, -1.05))

## K47: inventario com camera livre em 1a pessoa + status
## rapido no CTRL. Abrir/navegar/fechar sem confirmar nao
## move movel nem deixa residuo (camera/pessoa/mira/prompt);
## pegar sem confirmar volta ao lugar original; confirmar
## e o gesto explicito que move; CTRL mostra/esconde sem
## pausar e sem disparar atalho; fixo so na lista.
func _testar_k47_inventario() -> void:
    if _posicionando != "":
        _cancelar_posicionamento(false)
    if _carregando != "":
        _devolver(_carregando)
    if _modo_inventario or _cam_livre:
        _desativar_modo_inventario()
    if _hud_nova:
        _hud_nova.definir_status_visivel(false)
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    if _filho.sentado_em != "":
        _filho.encerrar_sentar()
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    if not _pecas["sofa"]["colocada"]:
        _colocar_no_layout_original("sofa")
    if _pecas["planta_2"]["colocada"]:
        _devolver("planta_2")
    _jogador.definir_visao(true, true)  # 3a: tem que voltar
    _jogador.ir_para(B(2.30, 2.60, 0.05), B(1.16, 1.48, 0.45))
    await get_tree().physics_frame
    await get_tree().physics_frame
    var foto_pecas := {}
    for id in _pecas:
        var no: Node3D = _pecas[id]["no"]
        foto_pecas[id] = [no.global_position,
            float(_pecas[id]["yaw"]),
            float(_pecas[id]["base_atual"]),
            bool(_pecas[id]["colocada"]), no.visible]
    var pecas_iguais := func() -> bool:
        for id in _pecas:
            var no2: Node3D = _pecas[id]["no"]
            var f: Array = foto_pecas[id]
            if bool(_pecas[id]["colocada"]) != bool(f[3]):
                return false
            if bool(f[3]) and (no2.global_position
                    .distance_to(f[0]) > 0.001
                    or absf(float(_pecas[id]["yaw"])
                        - float(f[1])) > 0.001):
                return false
        return true
    var mae_pos := _jogador.global_position
    var camera_ref := _camera
    # ciclo I lista -> I arrumar -> I normal, repetido 3x,
    # navegando a camera livre nos dois estados
    var ciclo_ok := true
    for volta in 3:
        await _apertar_tecla(KEY_I)
        ciclo_ok = ciclo_ok and _inventario.visible \
            and get_tree().paused and _cam_livre \
            and get_viewport().get_camera_3d() \
                == _camera_livre_no \
            and is_equal_approx(_camera_livre_no.fov, 72.0)
        var cam_antes := _camera_livre_no.global_position
        Input.action_press("mover_frente")
        await get_tree().create_timer(0.15).timeout
        Input.action_release("mover_frente")
        ciclo_ok = ciclo_ok \
            and _camera_livre_no.global_position \
                .distance_to(cam_antes) > 0.03 \
            and pecas_iguais.call() \
            and _jogador.global_position.distance_to(
                mae_pos) < 0.05
        await _apertar_tecla(KEY_I)
        ciclo_ok = ciclo_ok and not _inventario.visible \
            and _modo_inventario and _cam_livre \
            and not get_tree().paused
        cam_antes = _camera_livre_no.global_position
        Input.action_press("mover_direita")
        await get_tree().create_timer(0.15).timeout
        Input.action_release("mover_direita")
        ciclo_ok = ciclo_ok \
            and _camera_livre_no.global_position \
                .distance_to(cam_antes) > 0.03 \
            and pecas_iguais.call()
        await _apertar_tecla(KEY_I)
        _aviso_ate = 0.0
        _atualizar_mira()
        ciclo_ok = ciclo_ok and not _modo_inventario \
            and not _cam_livre and _camera == camera_ref \
            and get_viewport().get_camera_3d() == camera_ref \
            and bool(_jogador.get("terceira_pessoa")) \
            and _posicionando == "" and _carregando == "" \
            and pecas_iguais.call() \
            and _jogador.global_position.distance_to(
                mae_pos) < 0.05 \
            and not _prompt.text.begins_with("📋")
    # pegar sem confirmar: Esc volta ao lugar, I sai limpo
    await _apertar_tecla(KEY_I)
    await _apertar_tecla(KEY_I)
    await _mirar_de(Vector2(2.90, 3.30), Vector2(1.16, 1.48),
        0.45)
    var pegar_ok: bool = _mirada == "peca:sofa"
    await _apertar_tecla(KEY_E)
    pegar_ok = pegar_ok and _posicionando == "sofa"
    _camera_livre_no.global_position += Vector3(0.6, 0.3, 0.6)
    _seguir_fantasma()
    await _apertar_tecla(KEY_ESCAPE)
    pegar_ok = pegar_ok and _posicionando == "" \
        and _modo_inventario and _cam_livre \
        and pecas_iguais.call()
    await _mirar_de(Vector2(2.90, 3.30), Vector2(1.16, 1.48),
        0.45)
    await _apertar_tecla(KEY_E)
    pegar_ok = pegar_ok and _posicionando == "sofa"
    await _apertar_tecla(KEY_I)
    var sem_fantasma := true
    var pilha: Array = [_pecas["sofa"]["no"]]
    while not pilha.is_empty():
        var no3: Node = pilha.pop_back()
        if no3 is MeshInstance3D \
                and (no3 as MeshInstance3D).material_overlay \
                    in [_mat_fantasma_ok, _mat_fantasma_ruim]:
            sem_fantasma = false
        pilha.append_array(no3.get_children())
    pegar_ok = pegar_ok and not _modo_inventario \
        and not _cam_livre and _posicionando == "" \
        and sem_fantasma and pecas_iguais.call()
    # confirmar move (gesto explicito) e F devolve
    await _apertar_tecla(KEY_I)
    _escolher_do_inventario("planta_2")
    await _mirar_de(Vector2(2.30, 3.40), Vector2(2.30, 2.60),
        0.0)
    _seguir_fantasma()
    var confirmar_ok: bool = _posicionando == "planta_2" \
        and _fantasma_valido
    await _apertar_tecla(KEY_E)
    confirmar_ok = confirmar_ok \
        and _pecas["planta_2"]["colocada"] \
        and _posicionando == ""
    var planta_pos: Vector3 = (_pecas["planta_2"]["no"]
        as Node3D).global_position
    await _mirar_de(Vector2(planta_pos.x, -planta_pos.z + 0.9),
        Vector2(planta_pos.x, -planta_pos.z), 0.25)
    await _apertar_tecla(KEY_F)
    confirmar_ok = confirmar_ok \
        and not _pecas["planta_2"]["colocada"]
    await _apertar_tecla(KEY_I)
    confirmar_ok = confirmar_ok and not _modo_inventario \
        and not _cam_livre and pecas_iguais.call()
    # CTRL segurado mostra sem pausar, soltar esconde;
    # Ctrl+I nao dispara o atalho do inventario
    var ev_ctrl := InputEventKey.new()
    ev_ctrl.keycode = KEY_CTRL
    ev_ctrl.physical_keycode = KEY_CTRL
    ev_ctrl.pressed = true
    Input.parse_input_event(ev_ctrl)
    await get_tree().process_frame
    await get_tree().physics_frame
    var ctrl_ok: bool = _hud_nova.status_visivel() \
        and not get_tree().paused
    var ev_ctrl_i := InputEventKey.new()
    ev_ctrl_i.keycode = KEY_I
    ev_ctrl_i.physical_keycode = KEY_I
    ev_ctrl_i.ctrl_pressed = true
    ev_ctrl_i.pressed = true
    Input.parse_input_event(ev_ctrl_i)
    await get_tree().process_frame
    await get_tree().physics_frame
    ctrl_ok = ctrl_ok and not _inventario.visible \
        and not _modo_inventario
    ev_ctrl_i.pressed = false
    Input.parse_input_event(ev_ctrl_i)
    ev_ctrl.pressed = false
    Input.parse_input_event(ev_ctrl)
    await get_tree().process_frame
    await get_tree().physics_frame
    ctrl_ok = ctrl_ok and not _hud_nova.status_visivel()
    # fixo so com a lista aberta; fechar a lista desfaz
    await _apertar_tecla(KEY_I)
    _hud_nova.alternar_status()
    var fixo_ok: bool = _hud_nova.status_visivel()
    await _apertar_tecla(KEY_I)
    fixo_ok = fixo_ok and not _hud_nova.status_visivel()
    await _apertar_tecla(KEY_I)
    _hud_nova.alternar_status()
    fixo_ok = fixo_ok and not _hud_nova.status_visivel() \
        and not _modo_inventario
    # touch: segurar o botao de status mostra, soltar esconde
    var btn_status = _hud_nova.get("_btn_status")
    btn_status.button_down.emit()
    var touch_ok: bool = _hud_nova.status_visivel()
    btn_status.button_up.emit()
    touch_ok = touch_ok and not _hud_nova.status_visivel()
    print("TESTE_K47_INVENTARIO ciclo=", ciclo_ok,
        " pegar_sem_confirmar=", pegar_ok,
        " confirmar=", confirmar_ok, " ctrl=", ctrl_ok,
        " fixo_so_lista=", fixo_ok, " touch_segurar=",
        touch_ok, " ", "OK" if ciclo_ok and pegar_ok
        and confirmar_ok and ctrl_ok and fixo_ok
        and touch_ok else "FALHOU")
    # restaura a cena p/ o resto da suite
    for id in _pecas:
        var f2: Array = foto_pecas[id]
        var no4: Node3D = _pecas[id]["no"]
        no4.global_position = f2[0]
        no4.rotation.y = float(f2[1])
        no4.visible = bool(f2[4])
        _pecas[id]["yaw"] = float(f2[1])
        _pecas[id]["base_atual"] = float(f2[2])
        _pecas[id]["colocada"] = bool(f2[3])
        _pecas[id]["forma"].disabled = not bool(f2[3])
        _aplicar_overlay(id, null)
    _jogador.definir_visao(false, true)
    _jogador.ir_para(Vector3(-2.70, 0.15, -1.05),
        Vector3(0.10, 1.05, -1.05))
    _filho.definir_ativo(true)
    _gato.definir_ativo(true)
    _aviso_ate = 0.0
    _atualizar_mira()

## barramentos, streams e loop. Os 13 sons novos entram por
## contrato de nome em assets/sons/; o check conta quantos
## ja existem (10 antigos + presentes) em vez de cravar o
## total, p/ nao falhar enquanto os arquivos nao chegam --
## com todos presentes sao 24 (13 + chuveiro derivado da
## chuva dele). Ambientes ligam/desligam
## seguindo a presenca do arquivo, cooldown barra repeticao
## e parar_ambientes nao deixa loop vazando.
func _testar_audio() -> void:
    var buses: Array = Audio.barramentos()
    var streams: int = Audio.streams_carregados()
    var menu_stream: AudioStream = load(
        "res://assets/sons/musica_menu.ogg")
    var loop_ok := menu_stream is AudioStreamOggVorbis
    var novos := ["taxi_carro", "taxi_buzina", "pc_ligar",
        "pc_desligar", "microondas_bip",
        "microondas_funcionando", "gato_miado",
        "mercado_passando_compra", "mercado_burburinho",
        "caixa_registradora", "torneira", "descarga", "chuva",
        "chuveiro"]  # derivado da chuva dele (filtrado)
    var presentes := 0
    for nome in novos:
        if Audio.tem_som(nome):
            presentes += 1
    var ok: bool = "Musica" in buses and "Efeitos" in buses \
        and "Ambiente" in buses \
        and streams == Audio.sons_esperados() \
        and presentes == novos.size() and loop_ok
    # ambientes em loop: liga segue o arquivo, desliga para
    var ambientes_ok := true
    for nome in ["chuva", "mercado_burburinho",
            "microondas_funcionando", "torneira", "chuveiro"]:
        Audio.ambiente(nome, true)
        ambientes_ok = ambientes_ok \
            and Audio.ambiente_tocando(nome) \
                == Audio.tem_som(nome)
        Audio.ambiente(nome, false)
        ambientes_ok = ambientes_ok \
            and not Audio.ambiente_tocando(nome)
    # cooldown: segunda chamada seguida nunca toca
    var miado1: bool = Audio.gato_miado()
    var buzina1: bool = Audio.taxi_buzina()
    var cooldown_ok: bool = miado1 == Audio.tem_som("gato_miado") \
        and not Audio.gato_miado() \
        and buzina1 == Audio.tem_som("taxi_buzina") \
        and not Audio.taxi_buzina()
    # parar_ambientes (voltar ao menu) desliga tudo
    Audio.chuva(true, 0.8)
    Audio.mercado_burburinho(true)
    Audio.parar_ambientes()
    var parar_ok: bool = not Audio.chuva_tocando() \
        and not Audio.ambiente_tocando("mercado_burburinho")
    ok = ok and ambientes_ok and cooldown_ok and parar_ok
    print("TESTE_AUDIO barramentos=", buses, " streams=", streams,
        "/", Audio.sons_esperados(), " novos=", presentes,
        "/", novos.size(), " musica_loop=", loop_ok,
        " ambientes=", ambientes_ok, " cooldown=", cooldown_ok,
        " parar_ambientes=", parar_ok, " ",
        "OK" if ok else "FALHOU")

## --teste-menu (segunda metade): entrou pelo PLAY, abre a pausa
## e volta ao menu, que encerra o ciclo (ver menu.gd).
func _modo_teste_menu() -> void:
    if not OS.get_cmdline_user_args().has("--teste-menu"):
        return
    await get_tree().create_timer(1.0).timeout
    print("TESTE_MENU_ENTROU ok=true pos=", _jogador.global_position)
    _alternar_pausa()
    print("TESTE_MENU_PAUSA aberta=", _pausa.visible)
    var f := FileAccess.open("user://teste_menu_volta.flag",
        FileAccess.WRITE)
    if f:
        f.store_string("volta")
        f.close()
    _voltar_menu()

## ---------- evento da campainha (visita_evento.gd) ----------
## Espera o estado da visita (ou o fim do evento) com teto de
## tempo real, p/ teste e screenshot nao travarem a suite.
func _esperar_visita(estado_alvo: String,
        teto_s := 20.0) -> bool:
    var t := 0.0
    while t < teto_s:
        if estado_alvo == "" and not _visita.ativo():
            return true
        if _visita.estado() == estado_alvo:
            return true
        await get_tree().create_timer(0.1).timeout
        t += 0.1
    return false

## Vaso completo (pedido do Lukas): E abre a tampa, mae senta
## com contato medido (origem 0,175 = assento 0,46 - 0,285),
## E levanta, descarga toca e a tampa fecha no fim.
func _testar_vaso() -> void:
    _jogador.definir_visao(false, true)
    _jogador.ir_para(B(7.02, 1.30, 0.0), B(7.02, 0.54, 0.46))
    await get_tree().physics_frame
    # Lista 7 B1.4: privacidade — porta aberta recusa,
    # fechada usa (pensamento avisa, sem prompt de erro)
    if not _portas["banheiro"]["aberta"]:
        _alternar_porta("banheiro")
    var recusou_aberta: bool = not _casa.alternar(
        "banheiro_tampa_vaso") and not _casa.usando_vaso()
    _alternar_porta("banheiro")  # fecha
    var descargas_antes: int = Audio.descarga_vezes()
    var comecou: bool = recusou_aberta \
        and _casa.alternar("banheiro_tampa_vaso")
    var t := 0.0
    while _casa.fase_vaso() != "sentada" and t < 10.0:
        await get_tree().create_timer(0.1).timeout
        t += 0.1
    var sentada_ok: bool = comecou \
        and _casa.fase_vaso() == "sentada" \
        and _casa.esta_ligado("banheiro_tampa_vaso") \
        and _jogador.animacao_atual() == &"sentar" \
        and absf(_jogador.global_position.y - 0.175) < 0.02 \
        and absf(_jogador.global_position.x - 7.02) < 0.02 \
        and absf(_jogador.global_position.z + 0.54) < 0.02
    var levantou: bool = _casa.alternar("banheiro_tampa_vaso")
    t = 0.0
    while _casa.usando_vaso() and t < 10.0:
        await get_tree().create_timer(0.1).timeout
        t += 0.1
    var fim_ok: bool = levantou and not _casa.usando_vaso() \
        and not _casa.esta_ligado("banheiro_tampa_vaso") \
        and Audio.descarga_vezes() == descargas_antes + 1 \
        and absf(_jogador.global_position.x - 7.02) < 0.05 \
        and absf(_jogador.global_position.z + 1.30) < 0.05 \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    print("TESTE_VASO comecou=", comecou, " sentada=", sentada_ok,
        " origem_y=", snappedf(_jogador.global_position.y, 0.001),
        " levantou_e_descarga=", fim_ok, " ",
        "OK" if sentada_ok and fim_ok else "FALHOU")

## Acesso real ao banheiro como jogador (print do Lukas
## 2026-12-26: "nem o vaso e nem o chuveiro estao acessiveis").
## Dirige a mae com input de movimento (Input.action_press +
## yaw do olhar, como no TESTE_QUARTO_CIRCULACAO) e aperta E
## com evento de tecla de verdade, conferindo mira + prompt
## visivel em cada interativo: vaso, torneira, espelho, gaveta,
## porta do box e chuveiro (entrando no box).
func _dirigir_ate(alvo: Vector2) -> bool:
    Input.action_press("mover_frente")
    var chegou := false
    for i in 700:
        var pos := Vector2(_jogador.global_position.x,
            -_jogador.global_position.z)
        if pos.distance_to(alvo) < 0.13:
            chegou = true
            break
        var d := alvo - pos
        _jogador._yaw = atan2(-d.x, d.y)
        _jogador.rotation.y = _jogador._yaw
        _jogador._pitch = 0.0
        _jogador.pivo.rotation.x = 0.0
        await get_tree().physics_frame
    Input.action_release("mover_frente")
    _jogador.velocity = Vector3.ZERO
    await get_tree().physics_frame
    await get_tree().physics_frame
    return chegou

func _olhar_para_planta(alvo: Vector2, altura: float) -> void:
    var d := B(alvo.x, alvo.y, altura) - (_jogador.global_position
        + Vector3(0.0, 1.45, 0.0))
    _jogador._yaw = atan2(-d.x, -d.z)
    _jogador._pitch = clampf(atan2(d.y,
        Vector2(d.x, d.z).length()),
        deg_to_rad(-75.0), deg_to_rad(75.0))
    _jogador.rotation.y = _jogador._yaw
    _jogador.pivo.rotation.x = _jogador._pitch
    await get_tree().physics_frame
    await get_tree().physics_frame
    _aviso_ate = 0.0
    _atualizar_mira()

func _apertar_e() -> void:
    await _apertar_tecla(KEY_E)

## Aperta uma tecla de verdade (evento fisico, como jogador).
func _apertar_tecla(codigo: Key) -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var evento := InputEventKey.new()
    evento.physical_keycode = codigo
    evento.keycode = codigo  # teclado de verdade manda os
    # dois; o G do player le keycode, as acoes leem physical
    evento.pressed = true
    evento.set_meta("injetada", true)
    Input.parse_input_event(evento)
    # process_frame: o flush de input pode vir depois dos
    # physics frames no headless; sem isso o E chega atrasado
    # e age sobre a mira/posicao do passo seguinte (Fase C)
    await get_tree().process_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    var solta := InputEventKey.new()
    solta.physical_keycode = codigo
    solta.keycode = codigo
    solta.pressed = false
    Input.parse_input_event(solta)
    await get_tree().process_frame
    await get_tree().physics_frame

func _esperar_condicao(condicao: Callable,
        teto_s := 9.0) -> bool:
    var t := 0.0
    while t < teto_s:
        if condicao.call():
            return true
        await get_tree().create_timer(0.1).timeout
        t += 0.1
    return condicao.call()

## P0.2: mesma espera, mas em relogio de FISICA -- o teto e
## em segundos de fisica (frames a 60 Hz), igual ao relogio
## que move o filho. A de processo (create_timer) a
## time_scale=4 vence antes se o frame degradar e a fisica
## dilatar (teto de passos/frame), e o check oscilava.
func _esperar_condicao_fisica(condicao: Callable,
        teto_s := 9.0) -> bool:
    var frames := int(teto_s
        * float(Engine.physics_ticks_per_second))
    for i in frames:
        if condicao.call():
            return true
        await get_tree().physics_frame
    return condicao.call()

func _testar_banheiro_acesso() -> void:
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    # filho pode ter seguido a mae ate o banheiro nas rotinas:
    # tira os dois do caminho p/ dirigir sem esbarrar neles
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    _jogador.parar_animacao(false)
    if not _portas["banheiro"]["aberta"]:
        _alternar_porta("banheiro")
        await get_tree().create_timer(0.85).timeout
    _jogador.ir_para(B(5.85, 1.60, -0.05), B(7.02, 0.54, 0.46))
    await get_tree().physics_frame
    await get_tree().physics_frame
    # fecha a porta do banheiro de dentro (a folha aberta fica
    # atravessada na frente da pia; como jogador, fecha primeiro)
    await _dirigir_ate(Vector2(6.85, 1.55))
    await _olhar_para_planta(Vector2(6.05, 1.08), 1.05)
    var mira_porta_banheiro := _mirada
    await _apertar_e()
    await get_tree().create_timer(0.85).timeout
    var porta_banheiro_fechou: bool = \
        mira_porta_banheiro == "porta:banheiro" \
        and not _portas["banheiro"]["aberta"]
    # vaso: chega na frente, prompt aparece, E senta, E levanta
    var chegou_vaso: bool = await _dirigir_ate(Vector2(7.02, 1.30))
    await _olhar_para_planta(Vector2(7.02, 0.54), 0.46)
    var mira_vaso := _mirada
    var prompt_vaso: bool = _prompt.visible \
        and _prompt.text.contains("usar o vaso")
    await _apertar_e()
    var sentou: bool = await _esperar_condicao(
        func() -> bool: return _casa.fase_vaso() == "sentada")
    _aviso_ate = 0.0
    _atualizar_prompt()
    var prompt_levantar: bool = _prompt.visible \
        and _prompt.text.contains("levantar")
    await _apertar_e()
    var levantou: bool = await _esperar_condicao(
        func() -> bool: return not _casa.usando_vaso())
    # pia: torneira, espelho e gaveta da posicao natural em
    # frente a bancada
    var chegou_meio_pia: bool = await _dirigir_ate(
        Vector2(6.60, 1.30))
    var chegou_pia: bool = chegou_meio_pia \
        and await _dirigir_ate(Vector2(6.10, 1.05))
    var pos_pia := Vector2(_jogador.global_position.x,
        -_jogador.global_position.z)
    await _olhar_para_planta(Vector2(6.10, 0.28), 1.04)
    var mira_torneira := _mirada
    var prompt_torneira: bool = _prompt.visible \
        and _prompt.text.contains("torneira")
    await _apertar_e()
    var torneira_ligou: bool = _casa.esta_ligado(
        "banheiro_torneira")
    await _apertar_e()
    var torneira_desligou: bool = not _casa.esta_ligado(
        "banheiro_torneira")
    await _olhar_para_planta(Vector2(6.10, 0.19), 1.50)
    var mira_espelho := _mirada
    var prompt_espelho: bool = _prompt.visible \
        and _prompt.text.contains("armário do espelho")
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var espelho_abriu: bool = _casa.esta_ligado("banheiro_espelho")
    await _olhar_para_planta(Vector2(6.92, 0.19), 1.50)
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var espelho_fechou: bool = not _casa.esta_ligado(
        "banheiro_espelho")
    await _olhar_para_planta(Vector2(6.10, 0.62), 0.62)
    var mira_gaveta := _mirada
    var prompt_gaveta: bool = _prompt.visible \
        and _prompt.text.contains("gaveta")
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var gaveta_abriu: bool = _casa.esta_ligado("banheiro_gaveta")
    await _olhar_para_planta(Vector2(6.10, 0.82), 0.62)
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var gaveta_fechou: bool = not _casa.esta_ligado(
        "banheiro_gaveta")
    # box: abre a porta, entra, liga o chuveiro, desliga, sai
    # e fecha a porta
    var chegou_box: bool = await _dirigir_ate(Vector2(6.35, 1.55)) \
        and await _dirigir_ate(Vector2(6.20, 1.88))
    await _olhar_para_planta(Vector2(6.38, 2.20), 1.10)
    var mira_porta_box := _mirada
    var prompt_porta_box: bool = _prompt.visible \
        and _prompt.text.contains("porta do box")
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var box_abriu: bool = _casa.esta_ligado("banheiro_porta_box")
    var entrou_box: bool = await _dirigir_ate(Vector2(6.20, 2.45)) \
        and await _dirigir_ate(Vector2(6.12, 2.62))
    await _olhar_para_planta(Vector2(6.05, 3.02), 1.12)
    var mira_chuveiro := _mirada
    var prompt_chuveiro: bool = _prompt.visible \
        and _prompt.text.contains("chuveiro")
    await _apertar_e()
    var chuveiro_ligou: bool = _casa.esta_ligado(
        "banheiro_chuveiro")
    await _apertar_e()
    var chuveiro_desligou: bool = not _casa.esta_ligado(
        "banheiro_chuveiro")
    var saiu_box: bool = await _dirigir_ate(Vector2(6.20, 2.45)) \
        and await _dirigir_ate(Vector2(6.20, 1.88))
    await _olhar_para_planta(Vector2(5.80, 2.55), 1.10)
    await _apertar_e()
    await get_tree().create_timer(0.7).timeout
    var box_fechou: bool = not _casa.esta_ligado(
        "banheiro_porta_box")
    var ok: bool = porta_banheiro_fechou and chegou_vaso \
        and mira_vaso == "casa:banheiro_tampa_vaso" and prompt_vaso \
        and sentou and prompt_levantar and levantou \
        and chegou_pia \
        and mira_torneira == "casa:banheiro_torneira" \
        and prompt_torneira and torneira_ligou \
        and torneira_desligou \
        and mira_espelho == "casa:banheiro_espelho" \
        and prompt_espelho and espelho_abriu and espelho_fechou \
        and mira_gaveta == "casa:banheiro_gaveta" \
        and prompt_gaveta and gaveta_abriu and gaveta_fechou \
        and chegou_box \
        and mira_porta_box == "casa:banheiro_porta_box" \
        and prompt_porta_box and box_abriu and entrou_box \
        and mira_chuveiro == "casa:banheiro_chuveiro" \
        and prompt_chuveiro and chuveiro_ligou \
        and chuveiro_desligou and saiu_box and box_fechou
    print("TESTE_BANHEIRO_ACESSO porta=", porta_banheiro_fechou, "/", mira_porta_banheiro, " vaso=", chegou_vaso, "/", mira_vaso,
        "/", prompt_vaso, "/", sentou, "/", prompt_levantar, "/",
        levantou, " pia=", chegou_meio_pia, "/", chegou_pia, pos_pia, "/", mira_torneira, "/",
        prompt_torneira, "/", torneira_ligou, "/",
        torneira_desligou, " espelho=", mira_espelho, "/",
        prompt_espelho, "/", espelho_abriu, "/", espelho_fechou,
        " gaveta=", mira_gaveta, "/", prompt_gaveta, "/",
        gaveta_abriu, "/", gaveta_fechou, " box=", chegou_box, "/",
        mira_porta_box, "/", prompt_porta_box, "/", box_abriu, "/",
        entrou_box, "/", mira_chuveiro, "/", prompt_chuveiro, "/",
        chuveiro_ligou, "/", chuveiro_desligou, "/", saiu_box, "/",
        box_fechou, " ", "OK" if ok else "FALHOU")
    _filho.definir_ativo(true)
    _gato.definir_ativo(true)

## PC do escritorio (pedido do Lukas): uma tela so, teclado e
## mouse; ligar abre menu Trabalhar/Sair; Trabalhar senta na
## cadeira (estado honesto, sem logica de trabalho ainda);
## levantar encerra; Sair desliga.
func _testar_pc() -> void:
    _montar_layout_video()
    _jogador.definir_visao(false, true)
    _jogador.ir_para(B(8.65, 1.05, 0.0), B(8.65, 0.42, 1.0))
    await get_tree().physics_frame
    if _casa.esta_ligado("escritorio_pc"):
        _casa.alternar("escritorio_pc", true)
    var ligou: bool = _casa.alternar("escritorio_pc")
    var menu_ok: bool = ligou \
        and _casa.esta_ligado("escritorio_pc") \
        and _casa.menu_pc_aberto()
    var trabalhou: bool = _casa.trabalhar()
    await get_tree().create_timer(0.3).timeout
    var trabalho_ok: bool = trabalhou and _casa.trabalhando() \
        and not _casa.menu_pc_aberto() \
        and _sentado_em == "cadeira_escritorio"
    _levantar()
    var t := 0.0
    while (_sentado_em != "" or _casa.trabalhando()) and t < 5.0:
        await get_tree().create_timer(0.1).timeout
        t += 0.1
    var levantou_ok: bool = _sentado_em == "" \
        and not _casa.trabalhando() \
        and _casa.esta_ligado("escritorio_pc")
    _casa.alternar("escritorio_pc")  # reabre o menu
    var reabriu: bool = _casa.menu_pc_aberto()
    _casa.sair_pc()
    var sair_ok: bool = reabriu and not _casa.menu_pc_aberto() \
        and not _casa.esta_ligado("escritorio_pc")
    print("TESTE_PC menu=", menu_ok, " trabalhando=", trabalho_ok,
        " levantou=", levantou_ok, " sair=", sair_ok, " ",
        "OK" if menu_ok and trabalho_ok and levantou_ok
        and sair_ok else "FALHOU")
    # K43: sentada na cadeira do escritorio, E de verdade no
    # PC liga/abre o menu sem levantar, com gesto teclar_pc;
    # Trabalhar mantem as maos no mouse/teclado sobre a mesa;
    # E trabalhando levanta; em pe o E continua abrindo o menu.
    var sentou_k43: bool = _sentar("cadeira_escritorio")
    await get_tree().create_timer(2.6).timeout
    var mira_k43 := await _mirar_pc()
    var prompt_k43: bool = sentou_k43 \
        and _sentado_em == "cadeira_escritorio" \
        and mira_k43 == "casa:escritorio_pc" \
        and _prompt.text.contains("ligar o PC sentada")
    await _apertar_e()
    var ligou_sentada: bool = _casa.esta_ligado("escritorio_pc") \
        and _casa.menu_pc_aberto() \
        and _sentado_em == "cadeira_escritorio"
    var gesto_k43: bool = _jogador.pose_bracos_estado().get(
        "pose", &"") == &"teclar_pc"
    var trabalhou_sentada: bool = _casa.trabalhar() \
        and _casa.trabalhando() \
        and not _casa.menu_pc_aberto() \
        and _sentado_em == "cadeira_escritorio"
    await get_tree().create_timer(0.7).timeout
    var estado_maos: Dictionary = _jogador.pose_bracos_estado()
    var mao_dir: Vector3 = estado_maos.get("mao_direita",
        Vector3.ZERO)
    var mao_esq: Vector3 = estado_maos.get("mao_esquerda",
        Vector3.ZERO)
    # pulso acima do tampo (0,77) e antes do fundo da mesa:
    # alcanca mouse/teclado sem atravessar a escrivaninha
    var mao_sobre_mesa: bool = estado_maos.get("pose", &"") \
            == &"teclar_pc" \
        and float(estado_maos.get("peso", 0.0)) > 0.5 \
        and mao_dir.z > 0.26 and mao_esq.z > 0.26 \
        and _jogador.global_position.y + mao_dir.y > 0.77 \
        and _jogador.global_position.y + mao_esq.y > 0.77 \
        and _jogador.global_position.z + mao_dir.z < -0.60 \
        and _jogador.global_position.z + mao_esq.z < -0.60
    _aviso_ate = 0.0
    _atualizar_prompt()
    # com a logica ativa o painel de demandas abre e o
    # prompt principal fica atras dele por design; sem
    # painel, o prompt diz Trabalhando
    var prompt_trabalhando: bool = _prompt.text.contains(
        "Trabalhando no PC") or _painel_hud_aberto()
    await _mirar_pc()
    await _apertar_e()
    var e_levanta: bool = await _esperar_condicao(
        func() -> bool: return _sentado_em == "" \
            and not _casa.trabalhando()) \
        and _casa.esta_ligado("escritorio_pc")
    var mira_em_pe := await _mirar_pc()
    await _apertar_e()
    var em_pe_ok: bool = mira_em_pe == "casa:escritorio_pc" \
        and _casa.menu_pc_aberto() and _sentado_em == ""
    _casa.sair_pc()
    em_pe_ok = em_pe_ok and not _casa.menu_pc_aberto() \
        and not _casa.esta_ligado("escritorio_pc")
    print("TESTE_K43_PC_SENTADA prompt=", prompt_k43,
        " ligou_sentada=", ligou_sentada, " gesto=", gesto_k43,
        " trabalhando_sentada=", trabalhou_sentada,
        " mao_sobre_mesa=", mao_sobre_mesa,
        " prompt_trabalhando=", prompt_trabalhando,
        " e_levanta=", e_levanta, " em_pe=", em_pe_ok, " ",
        "OK" if prompt_k43 and ligou_sentada and gesto_k43
        and trabalhou_sentada and mao_sobre_mesa
        and prompt_trabalhando and e_levanta and em_pe_ok
        else "FALHOU")


## Mira o PC do escritorio de onde ela esta (K43: sentada ou
## em pe), pelo olhar real da camera; devolve a mirada.
func _mirar_pc() -> String:
    var mesa: Node3D = _pecas["escrivaninha"]["no"]
    var alvo: Vector3 = mesa.to_global(
        Vector3(0.20, 1.02, -0.10))
    var d: Vector3 = alvo - _camera.global_position
    _jogador._yaw = atan2(-d.x, -d.z)
    _jogador._pitch = clampf(
        atan2(d.y, Vector2(d.x, d.z).length()),
        deg_to_rad(-75.0), deg_to_rad(75.0))
    _jogador.rotation.y = _jogador._yaw
    _jogador.pivo.rotation.x = _jogador._pitch
    await get_tree().physics_frame
    await get_tree().physics_frame
    _aviso_ate = 0.0
    _atualizar_mira()
    return _mirada

## Fase B (lista aprovada): B1 pegar/mover/devolver movel so com
## o modo inventario ativo (I/Tab/papel; fechar a lista mantem o
## modo, I de novo desliga) -- fora dele E so usa a casa (sentar,
## abrir geladeira/micro-ondas); B2 TV so liga/desliga com o
## controle remoto na mao mirando nela. Tudo com tecla de
## verdade (E/I/F), mira e prompt conferidos nos dois modos.
func _testar_fase_b() -> void:
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    if _sentado_em != "":
        _levantar(true)
        _sentado_em = ""
    if _carregando != "":
        _devolver(_carregando)
    if _casa.carregando() != "":
        _casa.devolver()
    if _cozinha.carregando() != "":
        _cozinha.devolver()
    _modo_inventario = false
    _inventario.visible = false
    _jogador.inventario_aberto = false
    _sair_camera_livre()  # K47: reset sem camera presa
    _jogador.definir_visao(false, true)
    _montar_layout_video()
    if _casa.esta_ligado("sala_tv"):
        _casa.alternar("sala_tv", true)
    if _casa.superficie_objeto("controle_sala") != "mesa_centro":
        _casa.pegar("controle_sala")
        _casa.devolver()
    for id_porta in ["geladeira:Pivo_Porta_Geladeira",
            "geladeira:Pivo_Porta_Freezer",
            "microondas:Pivo_Porta_Microondas"]:
        if _cozinha.esta_aberto(id_porta):
            _cozinha.alternar(id_porta, true)
    # --- B1: sem modo, perto do sofa E senta (uso normal) ---
    var mira_sofa_perto := await _mirar_de(Vector2(2.30, 1.48),
        Vector2(1.16, 1.48), 0.30)
    var prompt_sentar: bool = _prompt.text.contains("sentar")
    await _apertar_e()
    var sentou_sem_modo: bool = _sentado_em == "sofa" \
        and _carregando == ""
    await _apertar_e()
    var levantou: bool = await _esperar_condicao(
        func() -> bool: return _sentado_em == "")
    # --- B1: sem modo, longe do sofa E/F nao pegam nem devolvem
    var mira_sofa_longe := await _mirar_de(Vector2(1.16, 3.60),
        Vector2(1.16, 1.48), 0.10)
    var prompt_dica: bool = _prompt.text.contains(
        "modo inventário") and not _prompt.text.begins_with("E — pegar")
    await _apertar_e()
    var nao_pegou_sem_modo: bool = _carregando == "" \
        and _pecas["sofa"]["colocada"] and _sentado_em == ""
    await _apertar_tecla(KEY_F)
    var nao_devolveu_sem_modo: bool = _pecas["sofa"]["colocada"]
    # --- B1: I abre a lista e ativa o modo; I fecha a lista e o
    # modo continua; E pega o sofa, F devolve carregando ---
    await _apertar_tecla(KEY_I)
    var abriu_e_ativou: bool = _inventario.visible \
        and _modo_inventario
    await _apertar_tecla(KEY_I)
    var fechou_e_manteve: bool = not _inventario.visible \
        and _modo_inventario
    await _mirar_de(Vector2(1.16, 3.60), Vector2(1.16, 1.48), 0.10)
    var prompt_pegar: bool = _prompt.text.contains("E — pegar")
    await _apertar_e()
    var pegou_com_modo: bool = _posicionando == "sofa"  # K47 fantasma
    await _apertar_tecla(KEY_F)
    var devolveu_com_modo: bool = _carregando == "" \
        and not _pecas["sofa"]["colocada"]
    _colocar_no_layout_original("sofa")
    # --- B1: I com a lista fechada desliga o modo; E nao pega ---
    await _apertar_tecla(KEY_I)
    var desligou: bool = not _modo_inventario \
        and not _inventario.visible
    await _mirar_de(Vector2(1.16, 3.60), Vector2(1.16, 1.48), 0.10)
    await _apertar_e()
    var nao_pegou_desligado: bool = _carregando == "" \
        and _pecas["sofa"]["colocada"]
    var b1_ok: bool = mira_sofa_perto == "peca:sofa" \
        and prompt_sentar and sentou_sem_modo and levantou \
        and mira_sofa_longe == "peca:sofa" and prompt_dica \
        and nao_pegou_sem_modo and nao_devolveu_sem_modo \
        and abriu_e_ativou and fechou_e_manteve and prompt_pegar \
        and pegou_com_modo and devolveu_com_modo and desligou \
        and nao_pegou_desligado
    print("TESTE_FASE_B_B1_MODO_INVENTARIO senta_sem_modo=",
        sentou_sem_modo, "/", levantou, " mira_longe=",
        mira_sofa_longe, " prompt_dica=", prompt_dica,
        " nao_pegou_sem=", nao_pegou_sem_modo, "/",
        nao_devolveu_sem_modo, " abriu_ativou=", abriu_e_ativou,
        " fechou_manteve=", fechou_e_manteve, " prompt_pegar=",
        prompt_pegar, " pegou_com=", pegou_com_modo, "/",
        devolveu_com_modo, " desligou=", desligou, "/",
        nao_pegou_desligado, " ", "OK" if b1_ok else "FALHOU")
    # --- B1 geladeira/micro: porta abre sem modo; corpo so move
    # com o modo ativo ---
    # de noroeste: de frente (oeste) a mae fica no arco da folha
    # (dobradica no canto sudoeste) e a porta recusa abrir nela
    var mira_gel_porta := await _mirar_de(Vector2(2.85, 4.75),
        Vector2(4.04, 4.09), 0.80)
    var prompt_gel: bool = _prompt.text.contains("abrir") \
        and _prompt.text.contains("para mover")
    await _apertar_e()
    var gel_abriu_sem_modo: bool = _cozinha.esta_aberto(
        "geladeira:Pivo_Porta_Geladeira") and _carregando == ""
    if gel_abriu_sem_modo:
        _cozinha.alternar("geladeira:Pivo_Porta_Geladeira", true)
    var mira_micro_porta := await _mirar_de(Vector2(3.20, 4.90),
        Vector2(4.10, 4.90), 1.12)
    await _apertar_e()
    var micro_abriu_sem_modo: bool = _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas") and _carregando == ""
    if micro_abriu_sem_modo:
        _cozinha.alternar("microondas:Pivo_Porta_Microondas", true)
    var mira_gel_corpo := await _mirar_de(Vector2(4.04, 2.90),
        Vector2(4.04, 4.09), 1.20)
    await _apertar_e()
    var gel_nao_moveu_sem_modo: bool = _carregando == "" \
        and _pecas["geladeira"]["colocada"]
    await _apertar_tecla(KEY_I)
    await _apertar_tecla(KEY_I)
    await _mirar_de(Vector2(4.04, 2.90), Vector2(4.04, 4.09), 1.20)
    await _apertar_e()
    var gel_moveu_com_modo: bool = _posicionando == "geladeira"
    await _apertar_tecla(KEY_F)
    var gel_devolveu: bool = _carregando == "" \
        and not _pecas["geladeira"]["colocada"]
    _colocar_no_layout_original("geladeira")
    var mira_micro_corpo := await _mirar_de(Vector2(3.45, 4.90),
        Vector2(4.10, 4.90), 1.30)
    await _apertar_e()
    var micro_moveu_com_modo: bool = _posicionando == "microondas"
    if micro_moveu_com_modo:
        await _apertar_tecla(KEY_F)
    var micro_devolveu: bool = _carregando == "" \
        and not _pecas["microondas"]["colocada"]
    await _apertar_tecla(KEY_I)
    var modo_desligado_b1: bool = not _modo_inventario
    _montar_layout_video()
    var b1_gel_micro_ok: bool = mira_gel_porta \
        == "cozinha:geladeira:Pivo_Porta_Geladeira" and prompt_gel \
        and gel_abriu_sem_modo \
        and mira_micro_porta \
        == "cozinha:microondas:Pivo_Porta_Microondas" \
        and micro_abriu_sem_modo \
        and mira_gel_corpo == "peca:geladeira" \
        and gel_nao_moveu_sem_modo and gel_moveu_com_modo \
        and gel_devolveu and mira_micro_corpo == "peca:microondas" \
        and micro_moveu_com_modo and micro_devolveu \
        and modo_desligado_b1
    print("TESTE_FASE_B_B1_GELADEIRA_MICRO gel_porta=",
        mira_gel_porta, "/", prompt_gel, "/", gel_abriu_sem_modo,
        " micro_porta=", mira_micro_porta, "/",
        micro_abriu_sem_modo, " gel_corpo=", mira_gel_corpo, "/",
        gel_nao_moveu_sem_modo, "/", gel_moveu_com_modo, "/",
        gel_devolveu, " micro_corpo=", mira_micro_corpo, "/",
        micro_moveu_com_modo, "/", micro_devolveu,
        " modo_desligado=", modo_desligado_b1, " ",
        "OK" if b1_gel_micro_ok else "FALHOU")
    # --- B2: TV sem controle nao liga (mira, prompt, E e API) ---
    # Check velho pos-distancia 1,6 m: de 2,15 a TV (4,13) fica
    # a 1,98 m e sem controle a mira e a da mao -- nao acende
    # mesmo (correto). Mira de 2,65 (1,48 m, dentro do alcance)
    # p/ provar prompt-dica/E recusando; com controle continua
    # do sofa (remoto, ALCANCE_CONTROLE_TV).
    var mira_tv_sem := await _mirar_de(Vector2(2.65, 1.25),
        Vector2(4.13, 1.25), 1.16)
    var prompt_tv_dica: bool = _prompt.text.contains(
        "pegue o controle")
    await _apertar_e()
    var tv_nao_ligou_sem: bool = not _casa.esta_ligado("sala_tv") \
        and not _casa.alternar("sala_tv") \
        and not _casa.esta_ligado("sala_tv")
    # pega o controle na mesa de centro (sem modo inventario)
    var mira_controle := await _mirar_de(Vector2(2.45, 1.97),
        Vector2(3.07, 1.97), 0.48)
    var prompt_controle: bool = _prompt.text.contains(
        "pegar controle")
    await _apertar_e()
    var pegou_controle: bool = _casa.carregando() \
        == "controle_sala"
    # com controle na mao mirando a TV: E liga e desliga, sem
    # pousar o controle
    await _mirar_de(Vector2(2.15, 1.25), Vector2(4.13, 1.25), 1.16)
    var mira_tv_com := _mirada
    var prompt_tv_ligar: bool = _prompt.text.contains(
        "ligar a TV")
    await _apertar_e()
    var tv_ligou_com: bool = _casa.esta_ligado("sala_tv") \
        and _casa.carregando() == "controle_sala"
    await _mirar_de(Vector2(2.15, 1.25), Vector2(4.13, 1.25), 1.16)
    await _apertar_e()
    var tv_desligou_com: bool = not _casa.esta_ligado("sala_tv") \
        and _casa.carregando() == "controle_sala"
    # solta o controle em superficie valida (mesa de centro)
    await _mirar_de(Vector2(2.45, 1.55), Vector2(2.94, 1.55), 0.46)
    await get_tree().physics_frame
    await get_tree().physics_frame
    await _apertar_e()
    var soltou_controle: bool = _casa.carregando() == "" \
        and _casa.superficie_objeto("controle_sala") \
        == "mesa_centro"
    # pega de novo e F devolve pra mesa de centro
    var mira_controle2 := await _mirar_de(Vector2(2.45, 1.55),
        Vector2(2.94, 1.55), 0.48)
    await _apertar_e()
    var pegou_controle2: bool = _casa.carregando() \
        == "controle_sala"
    await _apertar_tecla(KEY_F)
    var devolveu_controle: bool = _casa.carregando() == "" \
        and _casa.superficie_objeto("controle_sala") \
        == "mesa_centro"
    var b2_ok: bool = mira_tv_sem == "casa:sala_tv" \
        and prompt_tv_dica and tv_nao_ligou_sem \
        and mira_controle == "objeto:controle_sala" \
        and prompt_controle and pegou_controle \
        and mira_tv_com == "casa:sala_tv" and prompt_tv_ligar \
        and tv_ligou_com and tv_desligou_com and soltou_controle \
        and mira_controle2 == "objeto:controle_sala" \
        and pegou_controle2 and devolveu_controle
    print("TESTE_FASE_B_B2_TV_CONTROLE tv_sem=", mira_tv_sem, "/",
        prompt_tv_dica, "/", tv_nao_ligou_sem, " controle=",
        mira_controle, "/", prompt_controle, "/", pegou_controle,
        " tv_com=", mira_tv_com, "/", prompt_tv_ligar, "/",
        tv_ligou_com, "/", tv_desligou_com, " soltou=",
        soltou_controle, " devolveu=", mira_controle2, "/",
        pegou_controle2, "/", devolveu_controle, " ",
        "OK" if b2_ok else "FALHOU")
    _filho.definir_ativo(true)
    _gato.definir_ativo(true)

## ---------- Fase C: rotina de cozinhar C1-C9 ----------
## Sessao simulada inteira com E/F de verdade (input real,
## como a Fase B): geladeira -> bancada -> panela -> fogao
## (com recusas de micro/forno) -> mesa + gato durante o
## cozimento -> servir (pronta e passada) -> comer sentados
## (levantando no meio) -> pratos sujos na pia. Depois os
## outros destinos: sobra no micro-ondas e queijo no forno.
## O relogio do cozimento anda por avancar_tempo (placeholder
## de segundos reais, nao espera 25-35 s de suite).
func _modo_teste_ajuste2() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    await _testar_ajuste2()
    print("TESTE_AJUSTE2_FIM")
    get_tree().quit()

func _modo_teste_ajuste3() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    _testar_ajuste3(true)
    print("TESTE_AJUSTE3_FIM")
    get_tree().quit()

func _modo_teste_ajuste4() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    await _testar_ajuste4()
    print("TESTE_AJUSTE4_FIM")
    get_tree().quit()

func _modo_teste_ajuste5() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    await _testar_ajuste5()
    print("TESTE_AJUSTE5_FIM")
    get_tree().quit()

func _modo_teste_fase_c() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    await _testar_fase_c()
    print("TESTE_FASE_C_FIM")
    get_tree().quit()

func _modo_teste_correcoes() -> void:
    _montar_layout_video()
    await get_tree().physics_frame
    await _testar_fase_b()
    await _testar_fase_c()
    await _testar_correcoes_bc()
    print("TESTE_CORRECOES_FIM")
    get_tree().quit()

func _rotina_mirar(pos_planta: Vector2, alvo_planta: Vector2,
        altura: float) -> String:
    await _mirar_de(pos_planta, alvo_planta, altura)
    if _rotina.carregando() != "":
        _rotina.atualizar_fantasma()
        _atualizar_prompt()
    return _mirada

func _rotina_e(pos_planta: Vector2, alvo_planta: Vector2,
        altura: float) -> String:
    var mira := await _rotina_mirar(pos_planta, alvo_planta,
        altura)
    await _apertar_e()
    return mira

func _planta_no(no: Node3D) -> Vector2:
    return Vector2(no.global_position.x,
        -no.global_position.z)

func _testar_fase_c() -> void:
    # Setup honesto (auditoria 2026-12-29): na suite completa o
    # validar (K45/K47) e a Fase B deixam itens/portas/modo
    # inventario sujos e a Fase C falhava em cascata desde o
    # C1, embora isolada passasse. Reseta p/ o estado inicial.
    if _modo_inventario or _cam_livre:
        _desativar_modo_inventario()
    if _sentado_em != "":
        _levantar(true)
        _sentado_em = ""
    if _casa.carregando() != "":
        _casa.devolver()
    _cozinha.fechar_tudo()
    _rotina.resetar_estado_inicial()
    _montar_layout_video()
    # filho dormindo/sentado de teste anterior nao e chamado
    # pra comer (_chamar_filho_pra_comer recusa dormindo)
    _filho.acordar()
    _filho.encerrar_sentar()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    _jogador.definir_visao(false, true)
    # C1: abrir a geladeira e pegar a proteina (fogao)
    var mira := await _rotina_e(Vector2(3.00, 4.85),
        Vector2(3.73, 4.09), 0.80)
    var c1_ok: bool = mira.begins_with("cozinha:geladeira:") \
        and _cozinha.esta_aberto(
            "geladeira:Pivo_Porta_Geladeira")
    mira = await _rotina_mirar(Vector2(2.95, 4.60),
        Vector2(4.10, 4.29), 0.63)
    c1_ok = c1_ok and mira == "rotina:proteina" \
        and _prompt.text.contains("fogão")
    await _apertar_e()
    c1_ok = c1_ok and _rotina.carregando() == "proteina"
    # bancada (fantasma verde) e de volta pra geladeira
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.58),
        0.97)
    c1_ok = c1_ok and _rotina.local_item("proteina") == "bancada"
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.62),
        1.02)
    c1_ok = c1_ok and _rotina.carregando() == "proteina"
    await _rotina_e(Vector2(2.95, 4.60), Vector2(4.10, 4.29),
        0.63)
    c1_ok = c1_ok and _rotina.local_item("proteina") == "geladeira"
    await _rotina_e(Vector2(2.95, 4.60), Vector2(4.10, 4.29),
        0.63)
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.58),
        0.97)
    c1_ok = c1_ok and _rotina.local_item("proteina") == "bancada"
    # fecha a geladeira com a comida ja na bancada (mira a
    # folha aberta; mirar o interior pegaria outra comida)
    await _rotina_e(Vector2(3.00, 4.85), Vector2(3.32, 3.55),
        0.20)
    c1_ok = c1_ok and not _cozinha.esta_aberto(
        "geladeira:Pivo_Porta_Geladeira") \
        and _rotina.local_item("proteina") == "bancada"
    # C2: panela do armario baixo -> bancada, devolve e pega
    mira = await _rotina_e(Vector2(3.55, 4.65),
        Vector2(2.95, 5.24), 0.45)
    var c2_ok: bool = _cozinha.esta_aberto(
        "armario_baixo:Pivo_Porta_Esquerda")
    mira = await _rotina_mirar(Vector2(2.95, 4.90),
        Vector2(2.95, 5.59), 0.56)
    c2_ok = c2_ok and mira == "rotina:panela_guardada"
    await _apertar_e()
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.58),
        0.97)
    c2_ok = c2_ok and _rotina.local_item("panela_guardada") \
        == "bancada"
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _rotina_e(Vector2(2.95, 4.90), Vector2(2.95, 5.59),
        0.56)
    c2_ok = c2_ok and _rotina.local_item("panela_guardada") \
        == "armario_baixo"
    await _rotina_e(Vector2(2.95, 4.90), Vector2(2.95, 5.59),
        0.56)
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.58),
        0.97)
    c2_ok = c2_ok and _rotina.local_item("panela_guardada") \
        == "bancada" and _rotina.carregando() == ""
    print("TESTE_FASE_C_C1_C2 geladeira_bancada=", c1_ok,
        " panela_armario_bancada=", c2_ok,
        " ", "OK" if c1_ok and c2_ok else "FALHOU")

    # C3: comida dentro da panela (visual muda), F tira de volta
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.62),
        1.02)
    mira = await _rotina_mirar(Vector2(2.00, 4.90),
        Vector2(2.20, 5.62), 1.05)
    var c3_ok: bool = mira == "rotina:panela_guardada" \
        and _prompt.text.contains("dentro da panela")
    await _apertar_e()
    var panela: Dictionary = _rotina.item("panela_guardada")
    c3_ok = c3_ok and _rotina.carregando() == "" \
        and panela["comida_id"] == "proteina" \
        and _rotina.local_item("proteina") == "panela" \
        and panela["conteudo"]["raiz"].visible
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _apertar_tecla(KEY_F)
    c3_ok = c3_ok and _rotina.carregando() == "proteina" \
        and panela["comida_id"] == "" \
        and not panela["conteudo"]["raiz"].visible
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _apertar_e()
    c3_ok = c3_ok and panela["comida_id"] == "proteina"
    # C4: recusas -- panela de metal no micro, destino errado
    # no forno; o fogao aceita e comeca a cozinhar
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62),
        1.05)
    var c4_ok: bool = _rotina.carregando() == "panela_guardada"
    await _rotina_mirar(Vector2(3.30, 4.90), Vector2(4.10, 4.90),
        1.00)
    c4_ok = c4_ok and not _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "microondas" \
        and _rotina.ultimo_motivo().contains("metal")
    await _apertar_e()
    c4_ok = c4_ok and _rotina.carregando() == "panela_guardada" \
        and _prompt.text.contains("metal") \
        and not _cozinha.esta_aberto(
            "microondas:Pivo_Porta_Microondas")
    # Correcao C5: mirar a folha (fantasma fora do aparelho)
    # abre/fecha com a panela na mao, sem pousar
    await _rotina_mirar(Vector2(3.10, 4.65), Vector2(4.10, 4.90),
        1.12)
    c4_ok = c4_ok and _prompt.text.contains("abrir") \
        and _prompt.text.contains("continua na mão")
    await _apertar_e()
    c4_ok = c4_ok and _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas") \
        and _rotina.carregando() == "panela_guardada"
    _cozinha.alternar("microondas:Pivo_Porta_Microondas", true)
    c4_ok = c4_ok and not _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas") \
        and _rotina.carregando() == "panela_guardada"
    await _rotina_mirar(Vector2(1.05, 4.68), Vector2(1.05, 5.58),
        0.45)
    c4_ok = c4_ok and not _rotina.fantasma_valido() \
        and _rotina.ultimo_motivo().contains("fogão")
    await _apertar_e()
    c4_ok = c4_ok and _rotina.carregando() == "panela_guardada" \
        and _prompt.text.contains("fogão") \
        and not _cozinha.esta_aberto(
            "fogao_forno:Pivo_Porta_Forno")
    await _rotina_mirar(Vector2(1.05, 4.68), Vector2(1.20, 5.41),
        0.90)
    c4_ok = c4_ok and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "fogao"
    await _apertar_e()
    c4_ok = c4_ok and _rotina.local_item("panela_guardada") \
        == "fogao" and _rotina.esta_cozinhando()
    print("TESTE_FASE_C_C3_C4_RECUSAS na_panela_f_tira=", c3_ok,
        " micro_metal_forno_errado_fogao_ok=", c4_ok,
        " ", "OK" if c3_ok and c4_ok else "FALHOU")

    # C6: mesa posta (mae e filho) durante o cozimento
    await _rotina_e(Vector2(3.55, 4.85), Vector2(2.95, 5.54),
        1.80)
    await _rotina_e(Vector2(2.90, 4.90), Vector2(3.75, 5.54),
        1.80)
    # Ajuste 2: folha em movimento na frente do raio e a
    # mira dela (fechar); esperar o tween de abertura
    # terminar p/ mirar a louca pelo vao, como o jogador
    await get_tree().create_timer(0.65).timeout
    var c6_ok: bool = _cozinha.esta_aberto(
        "armario_alto:Pivo_Porta_Esquerda") \
        and _cozinha.esta_aberto(
            "armario_alto:Pivo_Porta_Direita")
    # diagnostico (integracao colo/camera 2026-12-28): qual
    # elo da mesa posta quebra, sem afrouxar assercao
    var c6_debug: Array = []
    if not c6_ok:
        c6_debug.append("portas_armario_fechadas")
    for id in ["prato_mae", "prato_filho", "talher_mae",
            "talher_filho", "copo_mae", "copo_filho"]:
        var no: Node3D = _rotina.item(id)["no"]
        mira = await _rotina_e(
            Vector2(no.global_position.x, 4.90),
            _planta_no(no), no.global_position.y + 0.02)
        if mira != "rotina:" + id \
                or _rotina.carregando() != id:
            c6_debug.append(id + ":mira=" + mira
                + ",carregando=" + _rotina.carregando())
        c6_ok = c6_ok and mira == "rotina:" + id \
            and _rotina.carregando() == id
        var lugar: Vector3 = _rotina.LUGARES[id]
        await _rotina_e(Vector2(2.10, 3.50),
            Vector2(2.10 + lugar.x, 4.15 - lugar.z), 0.85)
        if _rotina.local_item(id) != "mesa" \
                or _rotina.carregando() != "":
            c6_debug.append(id + ":local="
                + _rotina.local_item(id)
                + ",carregando=" + _rotina.carregando())
        c6_ok = c6_ok and _rotina.local_item(id) == "mesa" \
            and _rotina.carregando() == ""
    if not _rotina.esta_cozinhando():
        c6_debug.append("panela_nao_cozinhando:"
            + _rotina.estado_item("panela_guardada"))
    c6_ok = c6_ok and _rotina.esta_cozinhando()
    if not c6_ok:
        print("C6_DEBUG ", c6_debug,
            " filho_pos=", _filho.global_position,
            " mae_pos=", _jogador.global_position)
    # C7: racao do pote pra tigela, gato vem comer e esvazia
    _gato.global_position = Vector3(2.25, 0.0, -3.05)
    _gato.definir_ativo(true)
    mira = await _rotina_e(Vector2(5.08, 1.45),
        Vector2(4.80, 0.30), 0.30)
    var c7_ok: bool = mira == "rotina:pote_racao" \
        and _rotina.carregando() == "racao"
    await _rotina_e(Vector2(5.08, 1.35), Vector2(4.80, 0.72),
        0.08)
    c7_ok = c7_ok and _rotina.tigela_gato_cheia() \
        and _gato.quer_comer
    await _mirar_de(Vector2(5.08, 1.60), Vector2(4.80, 0.72),
        0.30)
    Engine.time_scale = 4.0
    var gato_comeu: bool = await _esperar_condicao(
        func() -> bool: return not _rotina.tigela_gato_cheia(),
        25.0)
    Engine.time_scale = 1.0
    c7_ok = c7_ok and gato_comeu and not _gato.quer_comer
    # C5: pronta com vapor (tempo placeholder avancado em
    # passos: o tempo real da mesa/gato tambem cozinhou)
    for i in 40:
        if _rotina.estado_item("panela_guardada") != "cozinhando":
            break
        _rotina.avancar_tempo(1.0)
    var vapor: Node3D = panela["conteudo"]["vapor"]
    var c5_ok: bool = _rotina.estado_item("panela_guardada") \
        == "pronta" and panela["conteudo"]["raiz"].visible \
        and vapor.visible
    print("TESTE_FASE_C_C5_C6_C7 pronta_vapor=", c5_ok,
        " mesa_postos_cozinhando=", c6_ok,
        " gato_comeu_tigela_vazia=", c7_ok,
        " ", "OK" if c5_ok and c6_ok and c7_ok else "FALHOU")

    # C8: servir a mae pronta; o resto passa do ponto no fogao
    # filho parado na sala ate servir: a rotina chama ele
    # pra cadeira quando o prato dele e servido (C9)
    _filho.global_position = Vector3(3.40, 0.0, -2.80)
    await _rotina_e(Vector2(1.05, 4.68), Vector2(1.20, 5.41),
        0.98)
    var c8_ok: bool = _rotina.carregando() == "panela_guardada"
    mira = await _rotina_mirar(Vector2(2.10, 3.50),
        Vector2(1.72, 3.91), 0.85)
    c8_ok = c8_ok and mira == "rotina:prato_mae" \
        and _prompt.text.contains("servir")
    await _apertar_e()
    c8_ok = c8_ok and _rotina.estado_item("prato_mae") \
        == "pronta" and int(_rotina.item("proteina")["porcoes"]) == 1
    var c8_etapa1 := c8_ok
    await _rotina_e(Vector2(1.05, 4.68), Vector2(1.20, 5.41),
        0.90)
    for i in 40:
        if _rotina.estado_item("panela_guardada") == "passada":
            break
        _rotina.avancar_tempo(1.0)
    c8_ok = c8_ok and _rotina.estado_item("panela_guardada") \
        == "passada"
    await _rotina_e(Vector2(1.05, 4.68), Vector2(1.20, 5.41),
        0.98)
    mira = await _rotina_mirar(Vector2(2.10, 3.50),
        Vector2(2.48, 3.91), 0.85)
    await _apertar_e()
    c8_ok = c8_ok and _rotina.estado_item("prato_filho") \
        == "passada" \
        and _rotina.estado_item("panela_guardada") == "suja" \
        and panela["comida_id"] == ""
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.58),
        0.97)
    _filho.definir_ativo(true)
    _filho.iniciar_ronda(1)
    # C9: mae senta, levanta no meio, senta e termina; filho
    # senta na cadeira dele e come a passada
    Engine.time_scale = 4.0
    mira = await _rotina_e(Vector2(1.72, 3.02),
        Vector2(1.72, 3.43), 0.45)
    var c9_ok: bool = _sentado_em == "cadeira_jantar_1"
    var c9_etapa1 := c9_ok
    var prog_meio: bool = await _esperar_condicao(
        func() -> bool:
            return _rotina.progresso_comer("mae") > 0.2, 8.0)
    await _apertar_e()
    var levantou: bool = await _esperar_condicao(
        func() -> bool: return _sentado_em == "", 8.0)
    c9_ok = c9_ok and prog_meio and levantou \
        and _rotina.estado_item("prato_mae") == "pronta" \
        and _rotina.progresso_comer("mae") > 0.2
    var c9_etapa2 := c9_ok
    await _rotina_e(Vector2(1.72, 3.02), Vector2(1.72, 3.43),
        0.45)
    var mae_comeu: bool = await _esperar_condicao(
        func() -> bool:
            return _rotina.estado_item("prato_mae") == "sujo",
        12.0)
    await _apertar_e()
    await _esperar_condicao(
        func() -> bool: return _sentado_em == "", 8.0)
    var filho_comeu: bool = await _esperar_condicao(
        func() -> bool:
            return _rotina.estado_item("prato_filho") == "sujo",
        30.0)
    Engine.time_scale = 1.0
    c9_ok = c9_ok and mae_comeu and filho_comeu
    # filho levanta e sai da frente da mesa
    await _esperar_condicao(
        func() -> bool: return _filho.sentado_em == "", 8.0)
    # pratos sujos pra cuba da pia, empilhando
    for id in ["prato_mae", "prato_filho"]:
        var no_prato: Node3D = _rotina.item(id)["no"]
        await _rotina_e(Vector2(2.10, 3.50),
            _planta_no(no_prato), 0.85)
        await _rotina_e(Vector2(1.75, 4.90),
            Vector2(1.75, 5.55), 0.82)
        c9_ok = c9_ok and _rotina.local_item(id) == "pia"
    var y_mae: float = (_rotina.item("prato_mae")["no"]
        as Node3D).global_position.y
    var y_filho: float = (_rotina.item("prato_filho")["no"]
        as Node3D).global_position.y
    c9_ok = c9_ok and absf(y_filho - y_mae) > 0.01
    print("TESTE_FASE_C_C8_C9 servir_pronta_passada_suja=",
        c8_ok, " comer_sentados_pia_empilha=", c9_ok,
        " etapas_c9=", [c9_etapa1, c9_etapa2, mae_comeu,
            filho_comeu],
        " filho_sentado=", _filho.sentado_em,
        " pratos=", [_rotina.estado_item("prato_mae"),
            _rotina.estado_item("prato_filho")],
        " ", "OK" if c8_ok and c9_ok else "FALHOU")

    # outros destinos: sobra no micro-ondas (porta fechada)
    # encenacao: filho/gato ja comeram (C7/C9); a ronda
    # deles na cozinha bloqueava mira/porta do forno na
    # suite completa (isolada passava) -- desliga e tira
    # do caminho, igual ao setup da Fase C
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    await _rotina_e(Vector2(3.00, 4.85), Vector2(3.73, 4.09),
        0.80)
    await _rotina_e(Vector2(3.10, 4.65), Vector2(4.10, 4.90),
        1.12)
    await get_tree().create_timer(0.6).timeout
    var micro_ok: bool = _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas")
    mira = await _rotina_e(Vector2(3.05, 3.95),
        Vector2(4.10, 3.81), 0.93)
    micro_ok = micro_ok and mira == "rotina:sobra" \
        and _rotina.carregando() == "sobra" \
        and _rotina.destino_comida("sobra") == "microondas"
    await _rotina_mirar(Vector2(3.30, 4.90), Vector2(4.10, 4.90),
        1.00)
    micro_ok = micro_ok and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "microondas"
    await _apertar_e()
    micro_ok = micro_ok and _rotina.local_item("sobra") \
        == "microondas" and not _rotina.esta_cozinhando()
    var micro_etapa1 := micro_ok
    # fecha a porta mirando a folha aberta (comida dentro)
    await _rotina_e(Vector2(3.30, 4.90), Vector2(3.75, 5.13),
        1.12)
    micro_ok = micro_ok and not _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas") \
        and _rotina.esta_cozinhando()
    await get_tree().create_timer(0.6).timeout
    _rotina.avancar_tempo(15.0)
    micro_ok = micro_ok and _rotina.estado_item("sobra") \
        == "pronta"
    var micro_etapa2 := micro_ok
    var mira_abrir_micro := await _rotina_e(
        Vector2(3.10, 4.65), Vector2(4.10, 4.90), 1.12)
    mira = await _rotina_e(Vector2(3.30, 4.90),
        Vector2(4.11, 4.98), 1.05)
    micro_ok = micro_ok and _rotina.carregando() == "sobra"
    var micro_etapa3 := micro_ok
    await _rotina_e(Vector2(3.55, 4.45), Vector2(4.10, 4.55),
        0.97)
    # panela suja lava na pia antes do queijo (Correcao C4):
    # pega a panela na bancada, E mirando a cuba lava
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.00, 5.62),
        0.86)
    await _apertar_e()
    var panela_lavada: bool = not panela["suja"] \
        and _rotina.carregando() == "panela_guardada"
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.58),
        0.97)
    # queijo na panela (lavada) pro forno, porta fechada
    await _rotina_e(Vector2(1.05, 4.30), Vector2(1.05, 5.27),
        0.45)
    await get_tree().create_timer(0.6).timeout
    var forno_ok: bool = _cozinha.esta_aberto(
        "fogao_forno:Pivo_Porta_Forno")
    mira = await _rotina_e(Vector2(3.05, 4.10),
        Vector2(4.10, 3.99), 0.93)
    forno_ok = forno_ok and mira == "rotina:queijo" \
        and _rotina.destino_comida("queijo") == "forno"
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _apertar_e()
    forno_ok = forno_ok and panela_lavada \
        and panela["comida_id"] == "queijo"
    var forno_etapa1 := forno_ok
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _rotina_mirar(Vector2(1.05, 4.68), Vector2(1.05, 5.58),
        0.45)
    forno_ok = forno_ok and _rotina.fantasma_valido() \
        and _rotina.fantasma_local() == "forno"
    var forno_ghost := forno_ok
    await _apertar_e()
    forno_ok = forno_ok and _rotina.local_item(
        "panela_guardada") == "forno" \
        and not _rotina.esta_cozinhando()
    var forno_dentro := forno_ok
    await _rotina_e(Vector2(1.05, 4.68), Vector2(1.05, 4.95),
        0.20)
    forno_ok = forno_ok and not _cozinha.esta_aberto(
        "fogao_forno:Pivo_Porta_Forno") \
        and _rotina.esta_cozinhando()
    var forno_etapa2 := forno_ok
    await get_tree().create_timer(0.6).timeout
    _rotina.avancar_tempo(40.0)
    forno_ok = forno_ok and _rotina.estado_item(
        "panela_guardada") == "pronta"
    var forno_etapa := forno_ok
    await _rotina_e(Vector2(1.05, 4.30), Vector2(1.05, 5.27),
        0.45)
    await get_tree().create_timer(0.6).timeout
    mira = await _rotina_e(Vector2(1.05, 4.68),
        Vector2(1.05, 5.58), 0.50)
    forno_ok = forno_ok and mira == "rotina:panela_guardada" \
        and _rotina.carregando() == "panela_guardada"
    if not forno_ok:
        print("FORNO_DEBUG porta_aberta=", _cozinha.esta_aberto(
            "fogao_forno:Pivo_Porta_Forno"),
            " mira=", mira, " carregando=",
            _rotina.carregando(), " panela_lavada=",
            panela_lavada, " comida_id=", panela["comida_id"],
            " conteudos=", panela.get("conteudos", []),
            " local_panela=", _rotina.local_item(
                "panela_guardada"),
            " local_queijo=", _rotina.local_item("queijo"),
            " estado_panela=", _rotina.estado_item(
                "panela_guardada"),
            " filho_pos=", _filho.global_position,
            " mae_pos=", _jogador.global_position,
            " prompt=", _prompt.text)
    print("TESTE_FASE_C_MICRO_FORNO sobra_micro_porta=", micro_ok,
        " queijo_forno_porta=", forno_ok,
        " etapas_micro=", [micro_etapa1, micro_etapa2,
            micro_etapa3],
        " etapas_forno=", [forno_etapa1, forno_ghost,
            forno_dentro, forno_etapa2, forno_etapa],
        " ", "OK" if micro_ok and forno_ok else "FALHOU")

## ---------- Correcoes B/C: bordas dos avaliadores ----------
## Um check por bug principal (B1-B6, C1-C5), com input real
## (E/I/F/clique) onde da; encenacao direta so p/ montar o
## cenario (prato limpo na mesa, filho dormindo, gato atras
## da porta), nunca p/ executar a acao testada.
func _clicar_esquerdo() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var evento := InputEventMouseButton.new()
    evento.button_index = MOUSE_BUTTON_LEFT
    evento.pressed = true
    Input.parse_input_event(evento)
    await get_tree().process_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    var solta := InputEventMouseButton.new()
    solta.button_index = MOUSE_BUTTON_LEFT
    solta.pressed = false
    Input.parse_input_event(solta)
    await get_tree().process_frame
    await get_tree().physics_frame

func _testar_correcoes_bc() -> void:
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.global_position = B(2.25, 3.05, 0.0)
    if _sentado_em != "":
        _levantar(true)
        _sentado_em = ""
    if _deitada_em != "":
        _levantar_da_cama()
    if _rotina.carregando() != "":
        _rotina.colocar_em(_rotina.carregando(), "bancada",
            Vector3(2.20, 0.97, -5.58))
    if _casa.carregando() != "":
        _casa.devolver()
    if _cozinha.carregando() != "":
        _cozinha.devolver()
    _modo_inventario = false
    _inventario.visible = false
    _jogador.inventario_aberto = false
    _sair_camera_livre()  # K47: reset sem camera presa
    _jogador.definir_visao(false, true)
    _montar_layout_video()
    if _casa.esta_ligado("sala_tv"):
        _casa.alternar("sala_tv", true)
    if _casa.superficie_objeto("controle_sala") != "mesa_centro":
        _casa.pegar("controle_sala")
        _casa.devolver()

    # B1: com controle na mao, I nao abre nem ativa; escolher
    # da lista tambem guarda; sentada, I nao abre
    await _mirar_de(Vector2(2.45, 1.97), Vector2(3.07, 1.97), 0.48)
    await _apertar_e()
    var b1_ok: bool = _casa.carregando() == "controle_sala"
    await _apertar_tecla(KEY_I)
    b1_ok = b1_ok and not _inventario.visible \
        and not _modo_inventario \
        and _prompt.text.contains("Mãos ocupadas")
    _escolher_do_inventario("sofa")
    b1_ok = b1_ok and _posicionando == "" \
        and _casa.carregando() == "controle_sala"
    await _apertar_tecla(KEY_F)
    b1_ok = b1_ok and _casa.carregando() == ""
    await _mirar_de(Vector2(2.30, 1.48), Vector2(1.16, 1.48), 0.30)
    await _apertar_e()
    b1_ok = b1_ok and _sentado_em == "sofa"
    await _apertar_tecla(KEY_I)
    b1_ok = b1_ok and not _inventario.visible \
        and not _modo_inventario \
        and _prompt.text.contains("sentada")
    await _apertar_e()
    b1_ok = b1_ok and await _esperar_condicao(
        func() -> bool: return _sentado_em == "")
    print("TESTE_CORRECAO_B1_INVENTARIO_OCUPADO ", b1_ok,
        " ", "OK" if b1_ok else "FALHOU")

    # B6: indicador persistente + dica da parte baixa do rack;
    # B5: clique com controle mirando a TV alterna igual ao E
    await _apertar_tecla(KEY_I)
    await _apertar_tecla(KEY_I)
    await _mirar_de(Vector2(1.16, 3.60), Vector2(1.16, 1.48), 0.10)
    var b6_ok: bool = _modo_inventario \
        and _prompt.text.begins_with("📋")
    await _mirar_de(Vector2(2.15, 1.25), Vector2(4.13, 1.25), 1.16)
    b6_ok = b6_ok and _prompt.text.begins_with("📋") \
        and _prompt.text.contains("parte baixa dele")
    await _apertar_tecla(KEY_I)
    b6_ok = b6_ok and not _modo_inventario
    await _mirar_de(Vector2(2.45, 1.97), Vector2(3.07, 1.97), 0.48)
    await _apertar_e()
    await _mirar_de(Vector2(2.15, 1.25), Vector2(4.13, 1.25), 1.16)
    await _clicar_esquerdo()
    var b5_ok: bool = _casa.esta_ligado("sala_tv") \
        and _casa.carregando() == "controle_sala"
    await _mirar_de(Vector2(2.15, 1.25), Vector2(4.13, 1.25), 1.16)
    await _clicar_esquerdo()
    b5_ok = b5_ok and not _casa.esta_ligado("sala_tv")
    await _apertar_tecla(KEY_F)
    print("TESTE_CORRECAO_B5_B6_CLIQUE_INDICADOR clique_tv=",
        b5_ok, " indicador_dica=", b6_ok,
        " ", "OK" if b5_ok and b6_ok else "FALHOU")

    # B3: controle em cima impede mover/devolver a mesa; sem
    # mesa de centro colocada, F nao devolve o controle
    await _apertar_tecla(KEY_I)
    await _apertar_tecla(KEY_I)
    await _mirar_de(Vector2(2.45, 1.55), Vector2(2.94, 1.55), 0.30)
    await _apertar_tecla(KEY_F)
    var b3_ok: bool = _pecas["mesa_centro"]["colocada"] \
        and _prompt.text.contains("em cima")
    await _mirar_de(Vector2(2.45, 1.55), Vector2(2.94, 1.55), 0.30)
    await _apertar_e()
    b3_ok = b3_ok and _carregando == "" \
        and _pecas["mesa_centro"]["colocada"]
    await _apertar_tecla(KEY_I)
    # encenacao: objetos pousam no rack e a mesa sai; pega o
    # controle e o F recusa (mesa fora da sala)
    for objeto_id in ["livro_sala", "xicara_sala",
            "controle_sala", "vaso_sala"]:
        _casa.colocar_em(objeto_id, "rack_tv",
            Vector3(4.05, 0.62, -1.90))
    _devolver("mesa_centro")
    b3_ok = b3_ok and not _pecas["mesa_centro"]["colocada"]
    _casa.pegar("controle_sala")
    await _apertar_tecla(KEY_F)
    b3_ok = b3_ok and _casa.carregando() == "controle_sala" \
        and _prompt.text.contains("mesa de centro")
    _colocar_no_layout_original("mesa_centro")
    await _apertar_tecla(KEY_F)
    b3_ok = b3_ok and _casa.carregando() == "" \
        and _casa.superficie_objeto("controle_sala") \
        == "mesa_centro"
    for objeto_id in ["livro_sala", "xicara_sala", "vaso_sala"]:
        _casa.pegar(objeto_id)
        _casa.devolver()
    print("TESTE_CORRECAO_B3_CONTROLE_MESA ", b3_ok,
        " ", "OK" if b3_ok else "FALHOU")

    # B2: bocejo bloqueia I/pegar/devolver e nao deita com a
    # lista; cama com mae deitada ou filho dormindo nao move;
    # _deitar aborta sem cama colocada
    _ir_dormir()
    var b2_ok: bool = _bocejando_para_cama
    await _apertar_tecla(KEY_I)
    b2_ok = b2_ok and not _inventario.visible \
        and not _modo_inventario and _deitada_em == ""
    b2_ok = b2_ok and not _pegar("sofa") \
        and not _devolver("sofa") \
        and _pecas["sofa"]["colocada"]
    _cancelar_bocejo()
    b2_ok = b2_ok and not _bocejando_para_cama
    _deitar()
    b2_ok = b2_ok and _deitada_em == "cama_casal" \
        and not _pegar("cama_casal") \
        and not _devolver("cama_casal") \
        and _pecas["cama_casal"]["colocada"]
    _levantar_da_cama()
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)
    _filho.dormindo = false
    _filho._dormir_fase = ""
    var centro_cama: Vector3 = (_pecas["cama_casal"]["no"]
        as Node3D).global_position
    _filho.forcar_dormindo(centro_cama,
        float(_pecas["cama_casal"]["yaw"]))
    b2_ok = b2_ok and not _pegar("cama_casal") \
        and not _devolver("cama_casal")
    _filho.dormindo = false
    _filho._dormir_fase = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _devolver("cama_casal")
    _deitar()
    b2_ok = b2_ok and _deitada_em == "" \
        and not _pecas["cama_casal"]["colocada"]
    _colocar_no_layout_original("cama_casal")
    print("TESTE_CORRECAO_B2_BOCEJO_CAMA ", b2_ok,
        " ", "OK" if b2_ok else "FALHOU")

    # B4: layout nao carrega com a mae sentada (nada teleporta);
    # levantou, carrega
    var b4_ok: bool = salvar_layout(
        "user://layout_teste_correcoes.json")
    _sentar("sofa")
    b4_ok = b4_ok and _sentado_em == "sofa" \
        and not carregar_layout(
            "user://layout_teste_correcoes.json") \
        and _motivo_layout.contains("sentada") \
        and _pecas["sofa"]["colocada"]
    _levantar(true)
    _sentado_em = ""
    b4_ok = b4_ok and carregar_layout(
        "user://layout_teste_correcoes.json")
    print("TESTE_CORRECAO_B4_LAYOUT_OCUPADO ", b4_ok,
        " ", "OK" if b4_ok else "FALHOU")

    await _testar_correcoes_c()
    await _testar_fechamento_bc()

func _pratos_limpos_na_mesa() -> void:
    # encenacao: pratos limpos nos lugares (a acao testada
    # depois e sempre com E de verdade)
    for prato_id in ["prato_mae", "prato_filho"]:
        var prato: Dictionary = _rotina.item(prato_id)
        prato["estado"] = "limpo"
        prato["progresso"] = 0.0
        var mesa: Node3D = _pecas["mesa_jantar"]["no"]
        _rotina.colocar_em(prato_id, "mesa",
            mesa.global_transform * _rotina.LUGARES[prato_id])

func _testar_correcoes_c() -> void:
    _montar_layout_video()
    _gato.global_position = B(3.40, 1.00, 0.0)
    # panela com queijo pronto na bancada (fim da Fase C);
    # pousa antes dos pratos (maos ocupadas nao pegam prato)
    if _rotina.carregando() == "panela_guardada":
        _rotina.colocar_em("panela_guardada", "bancada",
            Vector3(2.20, 0.97, -5.58))
    _pratos_limpos_na_mesa()
    var panela: Dictionary = _rotina.item("panela_guardada")

    # C1+C3: servir o filho chama; cadeira reservada p/
    # visita/ronda; mesa/cadeira em uso nao movem; mae pega o
    # prato, filho desiste, mae recoloca e a rechamada traz
    _filho.global_position = Vector3(3.40, 0.0, -2.80)
    _filho.definir_ativo(true)
    _filho.iniciar_ronda(1)
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    var c1_ok: bool = _rotina.carregando() == "panela_guardada"
    await _rotina_mirar(Vector2(2.10, 3.50), Vector2(2.48, 3.91),
        0.85)
    c1_ok = c1_ok and _prompt.text.contains("servir")
    await _apertar_e()
    c1_ok = c1_ok and _rotina.estado_item("prato_filho") \
        == "pronta"
    var c3_ok: bool = not _pegar("mesa_jantar") \
        and not _devolver("mesa_jantar") \
        and not _pegar("cadeira_jantar_2") \
        and _pecas["mesa_jantar"]["colocada"] \
        and _pecas["cadeira_jantar_2"]["colocada"]
    var ids_assentos: Array = assentos_para_filho().map(
        func(a: Dictionary) -> String: return a["id"])
    var ids_comer: Array = assentos_para_filho(true).map(
        func(a: Dictionary) -> String: return a["id"])
    c1_ok = c1_ok and not ids_assentos.has("cadeira_jantar_2") \
        and ids_comer.has("cadeira_jantar_2")
    # mae pousa a panela, pega o prato servido e o filho
    # desiste no meio do caminho (encenacao da desistencia)
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    await _rotina_e(Vector2(2.10, 3.50), Vector2(2.48, 3.91), 0.85)
    c1_ok = c1_ok and _rotina.carregando() == "prato_filho"
    _filho.encerrar_sentar()
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    await get_tree().create_timer(0.5).timeout
    c1_ok = c1_ok and _filho.sentado_em == ""
    # recoloca o prato no lugar: rechamada traz ele de volta
    await _rotina_e(Vector2(2.10, 3.50), Vector2(2.48, 3.91), 0.85)
    c1_ok = c1_ok and _rotina.local_item("prato_filho") == "mesa"
    Engine.time_scale = 4.0
    var filho_sentou: bool = await _esperar_condicao(
        func() -> bool:
            return _filho.sentado_em == "cadeira_jantar_2", 30.0)
    var filho_comeu: bool = await _esperar_condicao(
        func() -> bool:
            return _rotina.estado_item("prato_filho") == "sujo",
        30.0)
    Engine.time_scale = 1.0
    c1_ok = c1_ok and filho_sentou and filho_comeu
    await _esperar_condicao(
        func() -> bool: return _filho.sentado_em == "", 8.0)
    _filho.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    print("TESTE_CORRECAO_C1_FILHO_RECHAMADA ", c1_ok,
        " ", "OK" if c1_ok else "FALHOU")

    # C4: panela suja nao recebe comida; lavar na pia com E;
    # cozimento paralelo fogao+micro; micro ocupado recusa a
    # segunda; comida do micro some ao servir 2 porcoes
    _pratos_limpos_na_mesa()
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    await _rotina_mirar(Vector2(2.10, 3.50), Vector2(1.72, 3.91),
        0.85)
    await _apertar_e()  # serve a mae, panela fica suja
    var c4_ok: bool = _rotina.estado_item("panela_guardada") \
        == "suja" and panela["comida_id"] == ""
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    # legume da geladeira mirando a panela suja: nao promete
    # nem coloca (C5 junto)
    if not _cozinha.esta_aberto(
            "geladeira:Pivo_Porta_Geladeira"):
        await _rotina_e(Vector2(3.00, 4.85), Vector2(3.73, 4.09),
            0.80)
    var no_legume: Node3D = _rotina.item("legume")["no"]
    await _rotina_e(Vector2(2.95, _planta_no(no_legume).y),
        _planta_no(no_legume), no_legume.global_position.y + 0.02)
    c4_ok = c4_ok and _rotina.carregando() == "legume"
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.20, 5.62),
        1.05)
    var c5_ok: bool = _prompt.text.contains("suja") \
        and not _prompt.text.contains("colocar")
    await _apertar_e()
    c4_ok = c4_ok and _rotina.carregando() == "legume" \
        and panela["comida_id"] == ""
    # pousa o legume, lava a panela na pia, legume entra
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.58), 0.97)
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.00, 5.62),
        0.86)
    c5_ok = c5_ok and _prompt.text.contains("lavar")
    await _apertar_e()
    c4_ok = c4_ok and not panela["suja"] \
        and _rotina.carregando() == "panela_guardada"
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    await _rotina_e(Vector2(2.85, 4.90), Vector2(2.85, 5.62), 1.02)
    await _rotina_mirar(Vector2(2.00, 4.90), Vector2(2.20, 5.62),
        1.05)
    await _apertar_e()
    c4_ok = c4_ok and panela["comida_id"] == "legume"
    await _rotina_e(Vector2(2.00, 4.90), Vector2(2.20, 5.62), 1.05)
    await _rotina_e(Vector2(1.20, 4.68), Vector2(1.20, 5.41), 1.10)
    c4_ok = c4_ok and _rotina.local_item("panela_guardada") \
        == "fogao" and _rotina.esta_cozinhando()
    # sobra congelada no micro, porta fechada: paralelo
    if not _cozinha.esta_aberto("geladeira:Pivo_Porta_Freezer"):
        await _rotina_e(Vector2(3.00, 4.85), Vector2(3.73, 4.09),
            1.55)
    var no_congelada: Node3D = _rotina.item(
        "sobra_congelada")["no"]
    await _rotina_e(Vector2(2.95, _planta_no(no_congelada).y),
        _planta_no(no_congelada),
        no_congelada.global_position.y + 0.02)
    c4_ok = c4_ok and _rotina.carregando() == "sobra_congelada"
    if not _cozinha.esta_aberto(
            "microondas:Pivo_Porta_Microondas"):
        _cozinha.alternar("microondas:Pivo_Porta_Microondas",
            true)
        await get_tree().create_timer(0.6).timeout
    await _rotina_e(Vector2(3.30, 4.90), Vector2(4.10, 4.90), 1.00)
    c4_ok = c4_ok and _rotina.local_item("sobra_congelada") \
        == "microondas"
    # micro em uso nao move/devolve (C3)
    c3_ok = c3_ok and not _pegar("microondas") \
        and not _devolver("microondas") \
        and _pecas["microondas"]["colocada"]
    # segunda comida no micro ocupado recusa com motivo
    _rotina.colocar_em("sobra", "bancada",
        Vector3(2.70, 0.97, -5.58))
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.62),
        1.02)
    var segunda_ok: bool = _rotina.carregando() == "sobra"
    await _rotina_mirar(Vector2(3.30, 4.90), Vector2(4.10, 4.90),
        1.00)
    segunda_ok = segunda_ok and _prompt.text.contains("ocupado")
    await _apertar_e()
    segunda_ok = segunda_ok and _rotina.carregando() == "sobra" \
        and _rotina.local_item("sobra_congelada") == "microondas"
    await _rotina_e(Vector2(2.70, 4.90), Vector2(2.70, 5.58), 0.97)
    # fecha o micro mirando a folha; os dois cozinham juntos
    await _rotina_e(Vector2(3.30, 4.90), Vector2(3.75, 5.13), 1.12)
    await get_tree().create_timer(0.6).timeout
    c4_ok = c4_ok and segunda_ok and not _cozinha.esta_aberto(
        "microondas:Pivo_Porta_Microondas")
    _rotina.avancar_tempo(13.0)
    var paralelo_ok: bool = _rotina.estado_item(
        "sobra_congelada") == "pronta" \
        and _rotina.estado_item("panela_guardada") \
        == "cozinhando" \
        and float(_rotina.item("legume")["tempo"]) > 0.0
    _rotina.avancar_tempo(13.0)
    paralelo_ok = paralelo_ok and _rotina.estado_item(
        "panela_guardada") == "pronta"
    # tira a sobra do micro e serve 2 porcoes: some, mao livre
    _pratos_limpos_na_mesa()
    await _rotina_e(Vector2(3.10, 4.65), Vector2(4.10, 4.90), 1.12)
    await get_tree().create_timer(0.6).timeout
    await _rotina_e(Vector2(3.30, 4.90), Vector2(4.11, 4.98), 1.05)
    c4_ok = c4_ok and _rotina.carregando() == "sobra_congelada"
    await _rotina_mirar(Vector2(2.10, 3.50), Vector2(1.72, 3.91),
        0.85)
    await _apertar_e()
    await _rotina_mirar(Vector2(2.10, 3.50), Vector2(2.48, 3.91),
        0.85)
    await _apertar_e()
    # Fase E: consumida some da vista mas o item fica
    # escondido ("consumida") p/ save anterior restaurar
    var sumiu_ok: bool = _rotina.carregando() == "" \
        and _rotina.local_item("sobra_congelada") == "consumida" \
        and not (_rotina.item("sobra_congelada")["no"]
            as Node3D).visible \
        and _rotina.estado_item("prato_mae") in ["pronta", "passada"] \
        and _rotina.estado_item("prato_filho") in ["pronta", "passada"]
    c4_ok = c4_ok and paralelo_ok and sumiu_ok
    print("TESTE_CORRECAO_C3_C4_USO_PARALELO mesa_cadeira_micro=",
        c3_ok, " suja_lavar_paralelo_some=", c4_ok,
        " ", "OK" if c3_ok and c4_ok else "FALHOU")

    # C5: servir em prato ja servido nao promete; folha da
    # geladeira com comida na mao fecha sem pousar o fantasma
    await _rotina_e(Vector2(1.20, 4.68), Vector2(1.20, 5.70), 0.98)
    await _rotina_mirar(Vector2(2.10, 3.50), Vector2(1.72, 3.91),
        0.85)
    c5_ok = c5_ok and _prompt.text.contains("já está servido") \
        and not _prompt.text.contains("E — servir")
    await _apertar_e()
    c5_ok = c5_ok and _rotina.carregando() == "panela_guardada"
    await _rotina_e(Vector2(2.20, 4.90), Vector2(2.20, 5.62), 1.05)
    if not _cozinha.esta_aberto(
            "geladeira:Pivo_Porta_Geladeira"):
        await _rotina_e(Vector2(3.00, 4.85), Vector2(3.73, 4.09),
            0.80)
    var no_ovo: Node3D = _rotina.item("ovo")["no"]
    await _rotina_e(Vector2(2.95, _planta_no(no_ovo).y),
        _planta_no(no_ovo), no_ovo.global_position.y + 0.02)
    c5_ok = c5_ok and _rotina.carregando() == "ovo"
    await _rotina_mirar(Vector2(3.00, 4.85), Vector2(3.32, 3.55),
        0.20)
    c5_ok = c5_ok and _prompt.text.contains("fechar") \
        and _prompt.text.contains("continua na mão")
    await _apertar_e()
    c5_ok = c5_ok and not _cozinha.esta_aberto(
        "geladeira:Pivo_Porta_Geladeira") \
        and _rotina.carregando() == "ovo" \
        and _rotina.local_item("ovo") == "mao"
    await _apertar_tecla(KEY_F)  # devolve o ovo pra geladeira
    print("TESTE_CORRECAO_C5_PROMPTS_FOLHA ", c5_ok,
        " ", "OK" if c5_ok else "FALHOU")

    # C2: gato atras de porta fechada desiste sem travar a
    # ronda, tigela continua cheia; porta abre, ele volta
    if _cozinha.esta_aberto("fogao_forno:Pivo_Porta_Forno"):
        _cozinha.alternar("fogao_forno:Pivo_Porta_Forno", true)
        await get_tree().create_timer(0.6).timeout
    if _portas["quarto_principal"]["aberta"]:
        _alternar_porta("quarto_principal")
        await get_tree().create_timer(0.85).timeout
    _gato.global_position = B(6.30, 4.30, 0.0)
    _gato.definir_ativo(true)
    _gato.iniciar_ronda(1)
    await _rotina_e(Vector2(5.08, 1.45), Vector2(4.80, 0.30), 0.30)
    await _rotina_e(Vector2(5.08, 1.35), Vector2(4.80, 0.72), 0.08)
    var c2_ok: bool = _rotina.tigela_gato_cheia() \
        and _gato.quer_comer \
        and _prompt.text.contains("porta fechada")
    Engine.time_scale = 4.0
    var desistiu: bool = await _esperar_condicao(
        func() -> bool: return _gato.comer_esperando_porta, 30.0)
    c2_ok = c2_ok and desistiu and _rotina.tigela_gato_cheia() \
        and _gato.quer_comer and not _gato.comendo
    c2_ok = c2_ok and _rotina.prompt_item("tigela_gato") \
        .contains("porta fechada")
    _alternar_porta("quarto_principal")
    var gato_voltou: bool = await _esperar_condicao(
        func() -> bool:
            return not _rotina.tigela_gato_cheia(), 40.0)
    Engine.time_scale = 1.0
    c2_ok = c2_ok and gato_voltou and not _gato.quer_comer
    print("TESTE_CORRECAO_C2_GATO_PORTA ", c2_ok,
        " ", "OK" if c2_ok else "FALHOU")

## Fechamento B/C (re-aprovacao): soft-lock bocejo/telefone
## substituidos, F9 com comida no micro, prompt honesto do
## prato do filho, descida sem snap da rechamada e gesto do
## G substituindo sentar/trabalhar/deitar (soft-lock B).
func _testar_fechamento_bc() -> void:
    _montar_layout_video()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.global_position = B(4.60, 1.00, 0.0)
    if _sentado_em != "":
        _levantar(true)
        _sentado_em = ""
    _jogador.parar_animacao()
    _jogador.ir_para(B(3.40, 2.80, -0.05), B(2.30, 2.85, 0.9))

    # 1) bocejo -> trocar de roupa (pensando substitui):
    # flag limpa, nao deita, I abre depois da troca e o
    # _ir_dormir seguinte nao fica preso
    _ir_dormir()
    var f1_ok: bool = _bocejando_para_cama \
        and _jogador.animacao_atual() == &"bocejo"
    f1_ok = f1_ok and _casa.alternar(
        "guarda_roupa_roupas", false) \
        and not _bocejando_para_cama \
        and _casa.trocando_roupa() \
        and _jogador.animacao_atual() == &"pensando" \
        and _deitada_em == ""
    f1_ok = f1_ok and await _esperar_condicao(
        func() -> bool: return not _casa.trocando_roupa(), 6.0)
    _jogador.parar_animacao()
    await _apertar_tecla(KEY_I)  # abre lista + modo
    f1_ok = f1_ok and _modo_inventario and _inventario.visible
    await _apertar_tecla(KEY_I)  # fecha a lista, mantem o modo
    f1_ok = f1_ok and _modo_inventario \
        and not _inventario.visible
    await _apertar_tecla(KEY_I)  # sai do modo
    f1_ok = f1_ok and not _modo_inventario
    _ir_dormir()
    f1_ok = f1_ok and _bocejando_para_cama
    _cancelar_bocejo()
    f1_ok = f1_ok and not _bocejando_para_cama
    # telefone substituido por roupa e por sentar: encerra
    f1_ok = f1_ok and telefone_tocando(30.0) \
        and _telefone_ativo
    f1_ok = f1_ok and _casa.alternar(
        "guarda_roupa_roupas", false) \
        and not _telefone_ativo and _casa.trocando_roupa()
    f1_ok = f1_ok and await _esperar_condicao(
        func() -> bool: return not _casa.trocando_roupa(), 6.0)
    _jogador.parar_animacao()
    f1_ok = f1_ok and telefone_tocando(30.0) \
        and _telefone_ativo
    _sentar("sofa")
    f1_ok = f1_ok and not _telefone_ativo \
        and _sentado_em == "sofa"
    _levantar(true)
    f1_ok = f1_ok and await _esperar_condicao(
        func() -> bool: return _sentado_em == "", 4.0)
    _jogador.set_exaustao(0.0)
    print("TESTE_FECHAMENTO_BOCEJO_TELEFONE ", f1_ok,
        " ", "OK" if f1_ok else "FALHOU")

    # 2) F9 com comida no micro recusa (micro fora do lugar
    # do layout: teleportar deixava a comida flutuando);
    # tirou a comida, carrega e o micro volta
    _jogador.ir_para(B(3.40, 2.80, -0.05), B(2.30, 2.85, 0.9))
    var f2_ok: bool = salvar_layout(
        "user://layout_teste_fechamento.json")
    _colocar_em("microondas", Vector2(4.60, 2.00), 0.0)
    var micro_fora: Vector3 = (_pecas["microondas"]["no"]
        as Node3D).global_position
    f2_ok = f2_ok and _rotina.colocar_em("sobra",
        "microondas", micro_fora + Vector3(0.0, 0.15, 0.0)) \
        and _rotina.local_item("sobra") == "microondas"
    var sobra_pos: Vector3 = (_rotina.item("sobra")["no"]
        as Node3D).global_position
    f2_ok = f2_ok and not carregar_layout(
        "user://layout_teste_fechamento.json") \
        and _motivo_layout.contains("micro-ondas") \
        and (_pecas["microondas"]["no"] as Node3D) \
            .global_position.distance_to(micro_fora) < 0.01 \
        and (_rotina.item("sobra")["no"] as Node3D) \
            .global_position.distance_to(sobra_pos) < 0.01
    f2_ok = f2_ok and _rotina.colocar_em("sobra", "bancada",
        Vector3(2.70, 0.97, -5.58))
    f2_ok = f2_ok and carregar_layout(
        "user://layout_teste_fechamento.json") \
        and absf(float(_pecas["microondas"]["base_atual"])
            - 0.96) < 0.03
    print("TESTE_FECHAMENTO_F9_MICRO ", f2_ok,
        " ", "OK" if f2_ok else "FALHOU")

    # 3) prompt do prato do filho: mae na aproximacao ou
    # gato EM CIMA da cadeira = bloqueada, sem prometer
    # "vem sentar"; gato no chao nao ocupa o assento
    # (regressao Onda 3); liberou, volta a prometer
    _pratos_limpos_na_mesa()
    _rotina.item("prato_filho")["estado"] = "pronta"
    _jogador.ir_para(B(3.40, 2.80, -0.05), B(2.48, 3.91, 0.85))
    var f3_ok: bool = _rotina.prompt_item("prato_filho") \
        .contains("vem sentar")
    var aprox := Vector3.ZERO
    var pos_cadeira := Vector3.ZERO
    var altura_cadeira := 0.0
    for opcao in assentos_para_filho(true):
        if String(opcao["id"]) == "cadeira_jantar_2":
            aprox = opcao["aproximacao"]
            pos_cadeira = opcao["posicao"]
            altura_cadeira = float(opcao["altura_assento"])
    f3_ok = f3_ok and aprox != Vector3.ZERO \
        and altura_cadeira > 0.25
    _jogador.ir_para(aprox + Vector3(0.0, -0.05, 0.0),
        B(2.48, 3.91, 0.85))
    var prompt_mae: String = _rotina.prompt_item("prato_filho")
    f3_ok = f3_ok and prompt_mae.contains("bloqueada") \
        and not prompt_mae.contains("vem sentar")
    _jogador.ir_para(B(3.40, 2.80, -0.05), B(2.48, 3.91, 0.85))
    _gato.global_position = pos_cadeira  # no chao, y=0
    f3_ok = f3_ok and _rotina.prompt_item("prato_filho") \
        .contains("vem sentar")
    _gato.global_position = pos_cadeira \
        + Vector3(0.0, altura_cadeira, 0.0)  # em cima dela
    var prompt_gato: String = _rotina.prompt_item("prato_filho")
    f3_ok = f3_ok and prompt_gato.contains("bloqueada") \
        and not prompt_gato.contains("vem sentar")
    _gato.global_position = B(4.60, 1.00, 0.0)
    f3_ok = f3_ok and _rotina.prompt_item("prato_filho") \
        .contains("vem sentar")
    print("TESTE_FECHAMENTO_PROMPT_PRATO_FILHO ", f3_ok,
        " ", "OK" if f3_ok else "FALHOU")

    # 4) rechamada com o filho sentado no sofa: desce pela
    # fase normal (sem snap pra origem) e senta na cadeira.
    # P0.2 palco sem sobreposicao: mae longe (calcada, como
    # _testar_filho_sentado) e filho resetado no ponto 0 --
    # antes a mae nascia em cima dele (3.40, 2.80), a saida
    # da capsula demorava e o vigia cancelava o sentar.
    # Esperas em frames de fisica (teto em s de fisica).
    _rotina.item("prato_filho")["estado"] = "limpo"
    _jogador.ir_para(B(-2.7, 1.05, 0.15), B(0.1, 1.05, 1.05))
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    var dist_largada: float = _jogador.global_position \
        .distance_to(_filho.global_position)
    _filho.definir_ativo(true)
    _filho.iniciar_ronda(1)
    Engine.time_scale = 4.0
    var passo1: bool = dist_largada > 0.6 \
        and _filho.sentar_em("sofa", 30.0)
    passo1 = passo1 and await _esperar_condicao_fisica(
        func() -> bool:
            return _filho.sentado_em == "sofa" \
                and _filho.fase_sentar() == "sentado", 30.0)
    var y_sentado: float = _filho.global_position.y
    var passo2: bool = y_sentado > 0.05 \
        and _filho.sentar_em("cadeira_jantar_2", 30.0) \
        and _filho.sentado_em == "sofa" \
        and _filho.fase_sentar() == "descendo" \
        and absf(_filho.global_position.y - y_sentado) < 0.01
    # rechamada no meio da descida nao reinicia nem duplica
    passo2 = passo2 and _filho.sentar_em(
        "cadeira_jantar_2", 30.0) \
        and _filho.fase_sentar() == "descendo"
    # senta de verdade na cadeira (fase sentado, nao so a
    # subida) antes de encerrar
    var passo3: bool = await _esperar_condicao_fisica(
        func() -> bool:
            return _filho.sentado_em == "cadeira_jantar_2" \
                and _filho.fase_sentar() == "sentado",
        30.0)
    _filho.encerrar_sentar()
    var passo4: bool = await _esperar_condicao_fisica(
        func() -> bool: return _filho.sentado_em == "", 15.0)
    Engine.time_scale = 1.0
    var f4_ok: bool = passo1 and passo2 and passo3 and passo4
    print("TESTE_FECHAMENTO_FILHO_DESCIDA ", f4_ok,
        " passo1=", passo1, " passo2=", passo2,
        " passo3=", passo3, " passo4=", passo4,
        " dist_largada=", snappedf(dist_largada, 0.01),
        " sentado=", _filho.sentado_em,
        " fase=", _filho.fase_sentar(),
        " pos=", _filho.global_position,
        " ", "OK" if f4_ok else "FALHOU")
    _filho.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))

    # 5) G sentada no sofa: o gesto substitui o sentar e o
    # cancelamento restaura (estado limpo, capsula religada,
    # posicao de antes); I abre e ela senta de novo
    _jogador.parar_animacao()
    # ponto livre e longe do filho/gato (capsula religada em
    # cima de outro corpo/mesa era empurrada pela
    # despenetracacao e a posicao restaurada mudava)
    _filho.global_position = B(0.90, 5.20, 0.0)
    _gato.global_position = B(4.60, 1.00, 0.0)
    _jogador.ir_para(B(3.40, 2.80, -0.05), B(1.10, 1.48, 0.75))
    var pos_antes_g: Vector3 = _jogador.global_position
    _sentar("sofa")
    var f5_ok: bool = _sentado_em == "sofa" \
        and (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    await _apertar_tecla(KEY_G)
    var dist_g: float = _jogador.global_position.distance_to(
        pos_antes_g)
    var anim_g: StringName = _jogador.animacao_atual()
    # horizontal exato; o y assenta ~9 cm com a gravidade
    # nos frames do aperto de tecla
    var restaurou_g: bool = _sentado_em == "" \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled \
        and Vector2(_jogador.global_position.x,
            _jogador.global_position.z).distance_to(
            Vector2(pos_antes_g.x, pos_antes_g.z)) < 0.02 \
        and absf(_jogador.global_position.y
            - pos_antes_g.y) < 0.12 \
        and _jogador.animacao_atual() not in [&"",
            &"sentar", &"sentar_transicao"]
    await _apertar_tecla(KEY_I)  # abre lista + modo
    var inventario_g: bool = _modo_inventario \
        and _inventario.visible
    await _apertar_tecla(KEY_I)  # fecha a lista, mantem o modo
    await _apertar_tecla(KEY_I)  # sai do modo
    inventario_g = inventario_g and not _modo_inventario \
        and not _inventario.visible
    _jogador.parar_animacao()
    _sentar("sofa")
    var resentou_g: bool = _sentado_em == "sofa" \
        and (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    _levantar(true)
    resentou_g = resentou_g and _sentado_em == "" \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    f5_ok = f5_ok and restaurou_g and inventario_g \
        and resentou_g
    print("TESTE_FECHAMENTO_G_SENTADA restaurou=", restaurou_g,
        " dist=", snappedf(dist_g, 0.001),
        " anim=", anim_g,
        " inventario=", inventario_g,
        " resentou=", resentou_g,
        " ", "OK" if f5_ok else "FALHOU")

    # 6) G trabalhando no PC: gesto substitui o sentar da
    # cadeira do escritorio e encerra o trabalho (PC segue
    # ligado, menu fechado, estado limpo)
    _jogador.ir_para(B(8.65, 1.05, 0.0), B(8.65, 0.42, 1.0))
    if _casa.esta_ligado("escritorio_pc"):
        _casa.alternar("escritorio_pc", true)
    var f6_ok: bool = _casa.alternar("escritorio_pc") \
        and _casa.trabalhar() and _casa.trabalhando() \
        and _sentado_em == "cadeira_escritorio" \
        and (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    await _apertar_tecla(KEY_G)
    f6_ok = f6_ok and not _casa.trabalhando() \
        and _sentado_em == "" \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled \
        and _casa.esta_ligado("escritorio_pc") \
        and not _casa.menu_pc_aberto()
    _jogador.parar_animacao()
    _casa.sair_pc()
    print("TESTE_FECHAMENTO_G_PC ", f6_ok,
        " ", "OK" if f6_ok else "FALHOU")

    # 7) G deitada: gesto nao toca (nem avanca a lista), ela
    # nao cai com a capsula desligada e o E levanta limpo
    _deitar()
    var pos_deitada: Vector3 = _jogador.global_position
    var gesto_antes: int = _jogador._gesto_indice
    var f7_ok: bool = _deitada_em == "cama_casal" \
        and (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled
    await _apertar_tecla(KEY_G)
    await get_tree().create_timer(0.3).timeout
    f7_ok = f7_ok and _deitada_em == "cama_casal" \
        and _jogador.animacao_atual() in [&"deitar",
            &"deitar_transicao"] \
        and _jogador._gesto_indice == gesto_antes \
        and _jogador.global_position.distance_to(
            pos_deitada) < 0.01
    await _apertar_e()  # levanta pela transicao propria
    f7_ok = f7_ok and _levantando \
        and _jogador.animacao_atual() \
            == &"levantar_transicao"
    _jogador._acao_tempo = 0.01
    _jogador._process(0.05)  # fim natural -> de pe ao lado
    var centro_cama_g: Vector3 = (_pecas["cama_casal"]["no"]
        as Node3D).global_position
    f7_ok = f7_ok and _deitada_em == "" and not _levantando \
        and not _jogador.deitada \
        and not (_jogador.get_node("Colisao")
            as CollisionShape3D).disabled \
        and _jogador.global_position.distance_to(
            centro_cama_g) > 0.8
    _filho.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _jogador.set_exaustao(0.0)
    print("TESTE_FECHAMENTO_G_DEITADA ", f7_ok,
        " ", "OK" if f7_ok else "FALHOU")

## Campainha: policial nao entra (conversa na porta e sai),
## visita comum entra, conversa, ronda, senta e sai; sem
## atendimento a visita desiste. Um evento por vez.
func _testar_visita_campainha() -> void:
    if _visita == null:
        print("TESTE_VISITA_CAMPAINHA sem_componente FALHOU")
        return
    _visita.cancelar()
    _montar_layout_video()
    if _sentado_em != "":
        _levantar(true)
        _sentado_em = ""
    _filho.sentado_em = ""
    _filho.ir_para_ponto(Vector2(3.55, 2.80), Vector2(2.3, 2.85))
    _visita.escala_tempo = 6.0
    if _portas["entrada"]["aberta"]:
        _jogador.ir_para(B(2.6, 2.6, 0.15), B(0.0, 1.05, 1.0))
        await get_tree().physics_frame
        _alternar_porta("entrada")
        await get_tree().create_timer(0.85).timeout
    _jogador.parar_animacao()
    _jogador.ir_para(B(0.42, 1.85, 0.15), B(0.0, 1.05, 1.0))
    var tocou: bool = _visita.tocar_campainha("policial_m")
    var esperando_ok: bool = tocou and _visita.ativo() \
        and _visita.estado() == "esperando" \
        and _visita.aviso_visivel() \
        and not _visita.tocar_campainha("visita_m1")
    _alternar_porta("entrada")
    var conversa_porta_ok: bool = await _esperar_visita(
        "conversa_porta", 5.0) \
        and _visita.npc_no() != null \
        and _visita.npc_no().global_position.x < 0.0 \
        and not _visita.aviso_visivel() \
        and Conversa.esta_conversando(_visita.npc_no())
    var policial_saiu: bool = await _esperar_visita("", 10.0)
    # visita comum: porta aberta e mae perto -> entra sozinha
    var tocou2: bool = _visita.tocar_campainha("visita_f1")
    var chegou_sentado: bool = tocou2 and await _esperar_visita(
        "sentado", 25.0)
    await get_tree().create_timer(0.5).timeout  # tween de sentar
    var sentou_ok: bool = chegou_sentado \
        and _visita.npc_no() != null \
        and _visita.npc_no().global_position.x > 0.0 \
        and _visita.npc_no().global_position.y > 0.05
    var visita_saiu: bool = await _esperar_visita("", 15.0)
    # desistencia: porta fechada, mae longe, paciencia curta
    _jogador.ir_para(B(3.2, 2.6, 0.15), B(0.0, 1.05, 1.0))
    await get_tree().physics_frame
    if _portas["entrada"]["aberta"]:
        _alternar_porta("entrada")
        await get_tree().create_timer(0.85).timeout
    _visita.escala_tempo = 25.0
    var tocou3: bool = _visita.tocar_campainha("carteiro_f")
    var desistiu_ok: bool = tocou3 \
        and await _esperar_visita("", 10.0) \
        and not _visita.aviso_visivel()
    _visita.escala_tempo = 1.0
    var ok: bool = esperando_ok and conversa_porta_ok \
        and policial_saiu and sentou_ok and visita_saiu \
        and desistiu_ok
    print("TESTE_VISITA_CAMPAINHA esperando_aviso=",
        esperando_ok, " policial_conversa_porta=",
        conversa_porta_ok, " policial_saiu=", policial_saiu,
        " visita_entrou_sentou=", sentou_ok,
        " visita_saiu=", visita_saiu,
        " desistencia=", desistiu_ok,
        " sofa_colocada=", _pecas["sofa"]["colocada"],
        " mae_sentada=", _sentado_em,
        " filho_sentado=", _filho.sentado_em, " ",
        "OK" if ok else "FALHOU")

## Vistas de prova do evento da campainha.
## Atalho de desenvolvimento: so a Fase D.
func _modo_teste_fase_d() -> void:
    await get_tree().physics_frame
    await get_tree().physics_frame
    _montar_layout_video()
    await _testar_fase_d()
    print("TESTE_FASE_D_FIM")
    get_tree().quit()


func _testar_fase_d() -> void:
    if _logica:
        await _logica.testar_fase_d()


## Atalho de desenvolvimento: so a Fase E (save).
func _modo_teste_fase_e() -> void:
    await get_tree().physics_frame
    await get_tree().physics_frame
    _montar_layout_video()
    await _testar_fase_e()
    print("TESTE_FASE_E_FIM")
    get_tree().quit()


func _testar_fase_e() -> void:
    if _save:
        await _save.testar_fase_e()


func _preparar_vista_visita(vista: String) -> void:
    if _ajuda:
        _ajuda.visible = false
    if _legenda:
        _legenda.visible = false
    if _titulo:
        _titulo.visible = false
    match vista:
        "visita_porta":
            # policial esperando na porta aberta, aviso vermelho
            # no canto superior direito; mae longe p/ nao atender
            if not _portas["entrada"]["aberta"]:
                _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(2.75, 2.45, 0.15), B(-0.7, 1.05, 1.0))
            _visita.tocar_campainha("policial_f")
        "visita_conversa_porta":
            if not _portas["entrada"]["aberta"]:
                _alternar_porta("entrada")
            _jogador.definir_visao(true, true)
            _jogador.ir_para(B(1.35, 1.05, 0.15), B(0.0, 1.05, 1.0))
            _visita.tocar_campainha("carteiro_m")
        "visita_sentada":
            if not _portas["entrada"]["aberta"]:
                _alternar_porta("entrada")
            _jogador.definir_visao(false, true)
            _jogador.ir_para(B(0.42, 1.85, 0.15), B(0.0, 1.05, 1.0))
            _visita.escala_tempo = 8.0
            _visita.tocar_campainha("visita_f2")
            await _esperar_visita("sentado", 25.0)
            _visita.escala_tempo = 1.0
            _jogador.ir_para(B(3.15, 1.48, 0.15), B(1.24, 1.48, 0.5))


## ---------- Fase F (Lista 2): medir e quick wins ----------
## Modulos proprios (qualidade_visual.gd, overlay_performance.gd,
## direcao_luz.gd); aqui so a ligacao. Ordem na arvore: direcao de
## luz DEPOIS da logica, pra vencer o _atualizar_sol dela no mesmo
## frame sem editar a logica (ver cabecalho do direcao_luz.gd).
func _criar_fase_f() -> void:
    _qualidade = QualidadeVisual.new()
    _qualidade.name = "QualidadeVisual"
    add_child(_qualidade)
    # integracao: automatico fora de suite/medicao/foto (o cap
    # de 30 da Baixa no llvmpipe quebrava checks de tempo da
    # Fase C/D da logica final; no jogo ele continua valendo)
    var automatico := not _modo_menu
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--teste") or a.begins_with("--validar") \
                or a.begins_with("--medir") \
                or a.begins_with("--screenshot"):
            automatico = false
    _qualidade.setup(automatico)
    if not _modo_menu:
        _ao_mudar_qualidade(_qualidade.nivel_atual())
        _overlay = OverlayPerformance.new()
        _overlay.name = "OverlayPerformance"
        add_child(_overlay)
    _direcao_luz = DirecaoLuz.new()
    _direcao_luz.name = "DirecaoLuz"
    add_child(_direcao_luz)
    _direcao_luz.setup(self)
    # atalhos de prova/medicao: --hora=17.5 --qualidade=baixa
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--hora="):
            _direcao_luz.aplicar_hora(
                float(a.trim_prefix("--hora=")))
        elif a.begins_with("--qualidade="):
            var e := a.trim_prefix("--qualidade=")
            if e in QualidadeVisual.NIVEL_DA_ESCOLHA:
                var nivel: int = QualidadeVisual.NIVEL_DA_ESCOLHA[e]
                # o nivel forcado vale p/ quem consulta (H5:
                # Baixa desliga efeitos tambem na medicao)
                _qualidade_forcada = nivel
                QualidadeVisual.aplicar_nivel(nivel, get_viewport())
                _ao_mudar_qualidade(nivel)


## Nivel que a escolha salva representa agora (auto = nivel atual).
func _nivel_qualidade_escolhido() -> int:
    if _qualidade_forcada >= 0:
        return _qualidade_forcada
    var e: String = QualidadeVisual.escolha()
    if e == "auto":
        return _qualidade.nivel_atual() if _qualidade else 0
    return int(QualidadeVisual.NIVEL_DA_ESCOLHA[e])


## O sol mora aqui: qualidade baixa desliga a sombra dele (o atlas
## 512/1024 e o cap sao globais, no qualidade_visual.gd). No fundo
## do menu a sombra ja nasce desligada e continua assim.
func _ao_mudar_qualidade(nivel: int) -> void:
    var sol := get_node_or_null("Sol") as DirectionalLight3D
    if sol and not _modo_menu:
        sol.shadow_enabled = QualidadeVisual.sombra_ligada(nivel)


## F1: --medir=sala|cozinha encena a vista fixa, amostra e fecha
## (roteiro e numeros em MEDICAO_PERFORMANCE.md). Menu: menu.gd.
func _modo_medir() -> void:
    var cena := ""
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--medir="):
            cena = a.trim_prefix("--medir=")
    if cena not in ["sala", "cozinha", "exterior", "mercado",
            "espelho", "espelho_sem"]:
        return
    # base comparavel: Alta forcada (o automatico nao contamina a
    # medicao), salvo --qualidade= explicito pra medir outro nivel
    _qualidade.set_process(false)
    var tem_qualidade := false
    for a in OS.get_cmdline_user_args():
        tem_qualidade = tem_qualidade or a.begins_with("--qualidade=")
    if not tem_qualidade:
        QualidadeVisual.aplicar_nivel(0, get_viewport())
        _ao_mudar_qualidade(0)
    _alternar_porta("entrada")
    if cena in ["mercado", "espelho", "espelho_sem"] and _pedidos:
        # Fase J: mercado (casa oculta) e espelho ligado/desligado
        _pedidos.preparar_medicao(cena)
    elif cena == "exterior":
        _jogador.ir_para(B(-7.0, -4.6, 0.15), B(3.0, 2.0, 2.2))
    elif cena == "sala":
        _jogador.ir_para(B(0.7, 3.1, 0.15), B(3.9, 0.2, 0.9))
    else:
        _colocar_no_layout_original("geladeira")
        _colocar_em("microondas", Vector2(4.10, 4.90), -PI / 2.0)
        _jogador.ir_para(B(0.75, 3.2, 0.15), B(3.9, 5.1, 1.0))
    if _ajuda:
        _ajuda.visible = false
    await _overlay.medir(cena)
    get_tree().quit()


## F1/F4/F5 na suite: overlay desligado por padrao e mede de
## verdade, histerese da qualidade, direcao de luz por hora.
func _testar_fase_f() -> void:
    var overlay_ok: bool = _overlay != null \
        and not _overlay.esta_visivel()
    _overlay.definir_visivel(true)
    var m: Dictionary = _overlay.medidas()
    overlay_ok = overlay_ok and _overlay.esta_visivel() \
        and m.has("draw_calls") and m.has("primitivas") \
        and m.has("gpu_render_ms")
    _overlay.definir_visivel(false)
    overlay_ok = overlay_ok and not _overlay.esta_visivel()
    print("TESTE_FASE_F_F1_OVERLAY desligado_padrao_e_mede=",
        overlay_ok, " ", "OK" if overlay_ok else "FALHOU")
    var q: Dictionary = _qualidade.testar()
    _ao_mudar_qualidade(_nivel_qualidade_escolhido())
    var qualidade_ok: bool = q["histerese"] and q["niveis"]
    print("TESTE_FASE_F_F4_QUALIDADE histerese=", q["histerese"],
        " niveis_scaling_sombra_cap=", q["niveis"],
        " escolha=", q["escolha"], " ",
        "OK" if qualidade_ok else "FALHOU")
    var luz: Dictionary = _direcao_luz.testar()
    var luz_ok: bool = luz["meio_dia_pico"] and luz["noite_lua_fraca"] \
        and luz["tarde_dourada"] and luz["interpola"] \
        and luz["reaplica_logica"] \
        and luz["fog_exterior"] and luz["paleta"]
    print("TESTE_FASE_F_F5_LUZ meio_dia=", luz["meio_dia_pico"],
        " noite=", luz["noite_lua_fraca"],
        " dourado=", luz["tarde_dourada"],
        " interpola=", luz["interpola"],
        " reaplica_logica=", luz["reaplica_logica"],
        " fog=", luz["fog_exterior"], " ",
        "OK" if luz_ok else "FALHOU")


## ---------- Fase G (Lista 2): leveza estrutural ----------
## Modulo proprio (leveza_estrutural.gd: G1 luzes, G5 nao
## desenhar o invisivel, G6 fusao/materiais); aqui so a ligacao,
## depois de todos os componentes existirem.
func _criar_fase_g() -> void:
    if OS.get_cmdline_user_args().has("--leveza-off"):
        return
    _leveza = LevezaEstrutural.new()
    _leveza.name = "LevezaEstrutural"
    add_child(_leveza)
    _leveza.process_mode = Node.PROCESS_MODE_PAUSABLE
    _leveza.setup(self)


func _testar_fase_g() -> void:
    if _leveza == null:
        return
    var g: Dictionary = _leveza.testar()
    var ok: bool = g["sala_sem_banheiro"] \
        and g["sala_com_adjacentes"] and g["gate_fechado_fora"] \
        and int(g["max_luzes_comodo"]) <= 6 \
        and int(g["superficies_depois"]) \
            < int(g["superficies_antes"]) \
        and int(g["materiais_depois"]) \
            < int(g["materiais_antes"])
    print("TESTE_FASE_G_LEVEZA superficies=",
        g["superficies_antes"], "->", g["superficies_depois"],
        " materiais=", g["materiais_antes"], "->",
        g["materiais_depois"], " fundidas=", g["fundidas"],
        " max_luzes_comodo=", g["max_luzes_comodo"],
        " sala_sem_banheiro=", g["sala_sem_banheiro"],
        " gate_fechado_fora=", g["gate_fechado_fora"], " ",
        "OK" if ok else "FALHOU")


## ---------- Fase H (Lista 2): bonito sem pesar ----------
## Modulo proprio (beleza_visual.gd); aqui so a ligacao em dois
## tempos: materiais/rim/HUD ANTES da fusao G6 (bake entra na
## chave do material canonico), AO/blobs/efeitos DEPOIS dela
## (AO multiplica o vertex color que a fusao assou).
## --beleza-off desliga a fase inteira p/ A/B.
func _criar_fase_h_pre() -> void:
    if OS.get_cmdline_user_args().has("--beleza-off"):
        return
    _beleza = BelezaVisual.new()
    _beleza.name = "BelezaVisual"
    add_child(_beleza)
    _beleza.process_mode = Node.PROCESS_MODE_PAUSABLE
    _beleza.setup_pre(self)


func _criar_fase_h_pos() -> void:
    if _beleza:
        _beleza.setup_pos(self)


func _testar_fase_h() -> void:
    if _beleza == null:
        return
    var h: Dictionary = _beleza.testar()
    var ok: bool = int(h["bakes"]) >= 12 \
        and int(h["rim"]) >= 4 \
        and int(h["emissivos"]) >= 3 \
        and int(h["ao_escurecidos"]) > 1000 \
        and float(h["ao_media"]) < 0.99 \
        and float(h["ao_media"]) > 0.75 \
        and int(h["blobs"]) == 4 \
        and bool(h["blob_shader_ok"]) \
        and int(h["particulas"]) <= 60 \
        and bool(h["interruptor"])
    print("TESTE_FASE_H_BELEZA bakes=", h["bakes"],
        " rim=", h["rim"], " emissivos=", h["emissivos"],
        " ao_vertices=", h["ao_vertices"],
        " ao_escurecidos=", h["ao_escurecidos"],
        " ao_media=", snappedf(float(h["ao_media"]), 0.001),
        " blobs=", h["blobs"],
        " blob_shader_ok=", h["blob_shader_ok"],
        " particulas=", h["particulas"],
        " interruptor=", h["interruptor"], " ",
        "OK" if ok else "FALHOU")


## ---------- Fase I (Lista 2): exterior vivo + condominio ----------
## Modulos proprios (exterior_vivo.gd I1-I5, rota_condominio.gd
## + visita_evento.gd I6, diretor_cutscene.gd I7); aqui so a
## ligacao. Exterior ANTES da fusao G6 (esconde o exterior
## antigo e a cerca oeste/sul antes de fundir); diretor DEPOIS
## de logica/visita (ouve dia_comecou/dia_terminou dela).
## --exterior-off / --cutscene-off desligam p/ A/B.
func _criar_fase_i_pre() -> void:
    if OS.get_cmdline_user_args().has("--exterior-off"):
        return
    _exterior_vivo = ExteriorVivo.new()
    _exterior_vivo.name = "ExteriorVivo"
    add_child(_exterior_vivo)
    _exterior_vivo.process_mode = Node.PROCESS_MODE_PAUSABLE
    _exterior_vivo.setup(self)


## P1.3: backdrop definitivo do exterior inteiro (B aprovado
## pelo Lukas, padrao sem flag). Criado DEPOIS da fusao G6/AO
## da Fase H p/ nenhum dos dois tocar nas malhas do backdrop.
## --backdrop-prototipo gera tambem o lado A (F10 alterna);
## --exterior-a abre no A. --exterior-off desliga os dois.
func _criar_backdrop_prototipo() -> void:
    if _exterior_vivo == null:
        print("BACKDROP_P13 sem exterior (--exterior-off); "
            + "backdrop nao criado")
        return
    _backdrop_proto = BackdropPrototipo.new()
    _backdrop_proto.name = "BackdropPrototipo"
    add_child(_backdrop_proto)
    _backdrop_proto.process_mode = Node.PROCESS_MODE_ALWAYS
    _backdrop_proto.setup(self, _exterior_vivo)


func _criar_fase_i_pos() -> void:
    if _modo_menu or OS.get_cmdline_user_args().has(
            "--cutscene-off"):
        return
    _diretor = DiretorCutscene.new()
    _diretor.name = "DiretorCutscene"
    add_child(_diretor)
    _diretor.setup(self)


func _preparar_vista_fase_i(vista: String) -> void:
    for hud in [_ajuda, _legenda, _titulo, _prompt]:
        if hud:
            hud.visible = false
    if _fase_a and _fase_a.has_method("definir_celular_visivel"):
        _fase_a.definir_celular_visivel(false)
    _jogador.definir_visao(false, true)
    var hora := 8.0
    if vista.ends_with("17h"):
        hora = 17.5
    elif vista.ends_with("21h") or vista == "fase_i_fim_dia":
        hora = 21.5
    if _direcao_luz:
        _direcao_luz.aplicar_hora(hora)
    if vista.begins_with("fase_i_exterior"):
        _alternar_porta("entrada")
        _jogador.ir_para(B(-8.8, -5.9, 0.15), B(2.5, 1.8, 2.6))
    elif vista.begins_with("fase_i_janela"):
        _alternar_porta("entrada")
        _jogador.ir_para(B(2.2, 1.7, 0.15), B(0.8, -8.0, 2.3))
    elif vista.begins_with("fase_i_porta"):
        _jogador.ir_para(B(-0.7, 1.05, 0.15),
            B(-9.5, 1.05, 1.5))
    elif vista == "fase_i_area_comum":
        _jogador.ir_para(B(-1.2, 0.2, 0.15), B(-7.0, -4.5, 0.9))
    elif vista == "fase_i_abertura" and _diretor:
        _diretor.habilitado = true
        _diretor.tocar_abertura(1)
    elif vista == "fase_i_fim_dia" and _diretor:
        _diretor.habilitado = true
        _diretor.tocar_fim_dia(1)


func _testar_fase_i() -> void:
    if _exterior_vivo == null or _diretor == null:
        print("TESTE_FASE_I sem_modulo FALHOU")
        return
    var e: Dictionary = _exterior_vivo.testar()
    var particulas_total: int = int(e["particulas"]) \
        + (int(_beleza.testar()["particulas"]) if _beleza else 0)
    # P1.3: tetos novos combinados exterior vivo + backdrop
    # (tris <=3.500, pior moldura <=16 com vida, D0)
    var bp_med: Dictionary = _backdrop_proto.testar()["medidas"] \
        if _backdrop_proto else {}
    var tris_total: int = int(e["tris"]) \
        + int(bp_med.get("tris_b", 0))
    var draws_total: int = int(bp_med.get(
        "draws_pior_moldura", 99))
    var materiais_total: int = int(e["materiais"]) + 3
    var exterior_ok: bool = tris_total <= 3500 \
        and draws_total <= 16 \
        and materiais_total <= 7 \
        and int(bp_med.get("janelas_pintadas", 0)) >= 400 \
        and particulas_total <= 60 \
        and e["dia_apagado"] and e["noite_acesa"] \
        and e["grupos_direcao"] and e["portaria"] and e["bloco_a"] \
        and int(e["placas"]) >= 5 and e["fechamento"]
    print("TESTE_FASE_I_EXTERIOR tris=", tris_total,
        " draws_pior_moldura=", draws_total,
        " draws_sala=", e["draws_sala"],
        " materiais=", materiais_total,
        " janelas_pintadas=", bp_med.get("janelas_pintadas", 0),
        " particulas_total=", particulas_total,
        " noite_acesa=", e["noite_acesa"], " ",
        "OK" if exterior_ok else "FALHOU")
    var g: Dictionary = _visita._grafo.testar()
    _visita._id = "faztudo_m"
    _visita._servico = false
    var faztudo_fora: bool = not _visita.entra_na_casa()
    _visita._servico = true
    var faztudo_entra: bool = _visita.entra_na_casa()
    _visita._id = ""
    _visita._servico = false
    var grafo_ok: bool = g["chegada_termina_na_porta"] \
        and g["porta_fechada_sem_rota"] \
        and g["porta_aberta_com_rota"] \
        and g["saida_termina_na_portaria"] \
        and g["amigo_via_area_comum"] \
        and g["profissional_sem_area"] \
        and int(g["ronda_pontos"]) == 4 and g["slot"] \
        and g["watchdog"] and faztudo_fora and faztudo_entra
    print("TESTE_FASE_I_VISITA_GRAFO nos=", g["nos"],
        " arestas=", g["arestas"],
        " chegada=", g["chegada_pontos"],
        " porta_fechada_sem_rota=", g["porta_fechada_sem_rota"],
        " slot=", g["slot"], " watchdog=", g["watchdog"],
        " faztudo_so_com_servico=", faztudo_fora and faztudo_entra,
        " ", "OK" if grafo_ok else "FALHOU")
    var c: Dictionary = _diretor.testar()
    var cutscene_ok: bool = c["skip_sem_evento_meio"] \
        and c["balao_pausa_cena"] and c["fim_dia_salva_resumo"] \
        and c["relogio_pausado_na_cena"] and c["mundo_vivo"] \
        and c["restaurado"] \
        and c["tela_comandos_portao_e_3_dispositivos"]
    if _backdrop_proto:
        var bp: Dictionary = _backdrop_proto.testar()
        var bp_ok: bool = bp["atlas"] and int(bp["nos_b"]) >= 4 \
            and bp["sombra_only"] and bp["toggle_a"] \
            and bp["toggle_b"] and bp["placa_taxi"] \
            and float(bp["noite_uniform"]) > 0.95 \
            and int(bp["colisao_formas"]) >= 8
        print("TESTE_BACKDROP_PROTO nos_b=", bp["nos_b"],
            " tris_a=", bp["medidas"]["tris_a_substituidos"],
            " tris_b=", bp["medidas"]["tris_b"],
            " sombra_only=", bp["sombra_only"],
            " toggle_a=", bp["toggle_a"],
            " toggle_b=", bp["toggle_b"],
            " placa_taxi=", bp["placa_taxi"],
            " colisao_formas=", bp["colisao_formas"], " ",
            "OK" if bp_ok else "FALHOU")
    print("TESTE_FASE_I_CUTSCENE skip_sem_meio=",
        c["skip_sem_evento_meio"],
        " balao_pausa=", c["balao_pausa_cena"],
        " fim_salva_resumo=", c["fim_dia_salva_resumo"],
        " relogio_pausado=", c["relogio_pausado_na_cena"],
        " restaurado=", c["restaurado"], " ",
        "OK" if cutscene_ok else "FALHOU")


## ---------- Fase J (Lista 2): pedidos das filhas ----------
## Modulo proprio (pedidos_filhas.gd: J1 roupa do filho, J2
## espelho por copia espelhada, J3 mercado de taxi) ligado nas
## APIs finais: saldo logica.saldo, estoque via cozinha_rotina,
## save estado_save/aplicar_estado_save da campanha, relogio
## pausado na ida (decisoes no cabecalho do modulo). Aqui so a
## ligacao: mira "pedido:", prompt/E, vistas fase_j_*,
## --medir=mercado|espelho|espelho_sem e os checks.
## --espelho-off desliga o J2.
func _criar_fase_j() -> void:
    if _modo_menu:
        return
    _pedidos = PedidosFilhas.new()
    _pedidos.name = "PedidosFilhas"
    add_child(_pedidos)
    # mundo congela na pausa/leitura modal, como os componentes
    # da logica (correcao D); fade/taxi/espelho param junto
    _pedidos.process_mode = Node.PROCESS_MODE_PAUSABLE
    _pedidos.setup(self)
    # K9: pracinha substitui a area do taxi (bancos alinhados,
    # container movido, placa alta na calcada); criancas
    # placeholder do rig do filho ate as bases do Lukas
    _pracinha = Pracinha.new()
    _pracinha.name = "Pracinha"
    _pracinha.process_mode = Node.PROCESS_MODE_PAUSABLE
    _pracinha.construir(self, {"jogador": _jogador,
        "filho": _filho, "avisar": _avisar,
        "fala": func(no, texto):
            _fase_a.mostrar_fala(no, texto, 3.5, 1.45)})
    _pedidos.pracinha = _pracinha


func _modo_teste_fase_j() -> void:
    await _testar_fase_j()
    print("TESTE_FASE_J_FIM")
    get_tree().quit()


func _testar_fase_j() -> void:
    if _pedidos == null:
        print("TESTE_FASE_J sem_modulo FALHOU")
        return
    var j: Dictionary = await _pedidos.testar()
    var roupa_ok: bool = j["roupa_variantes"] \
        and j["roupa_persiste"]
    print("TESTE_FASE_J_J1_ROUPA_FILHO variantes=",
        j["roupa_nomes"], " persiste_estado_save=",
        j["roupa_persiste"], " ", "OK" if roupa_ok else "FALHOU")
    var espelho_ok: bool = j["espelho_liga"] \
        and j["espelho_sincroniza"] and j["espelho_desliga"]
    print("TESTE_FASE_J_J2_ESPELHO liga=", j["espelho_liga"],
        " sincroniza_pose=", j["espelho_sincroniza"],
        " desliga_longe=", j["espelho_desliga"], " ",
        "OK" if espelho_ok else "FALHOU")
    var mercado_ok: bool = j["taxi_chama_dispensa_chega"] \
        and j["casa_oculta_mercado"] and j["npcs_mercado"] \
        and j["cancelar_sem_comprar"] \
        and j["sem_saldo_bloqueia"] \
        and j["compra_caixa_deduz"] \
        and j["volta_estoque_aviso"] \
        and j["relogio_pausado_ida"]
    print("TESTE_FASE_J_J3_MERCADO taxi=",
        j["taxi_chama_dispensa_chega"],
        " casa_oculta=", j["casa_oculta_mercado"],
        " npcs_operador_sentado=", j["npcs_mercado"],
        " cancelar=", j["cancelar_sem_comprar"],
        " sem_saldo_bloqueia=", j["sem_saldo_bloqueia"],
        " compra_caixa_deduz=", j["compra_caixa_deduz"],
        " volta_estoque_aviso=", j["volta_estoque_aviso"],
        " relogio_pausado=", j["relogio_pausado_ida"], " ",
        "OK" if mercado_ok else "FALHOU")
