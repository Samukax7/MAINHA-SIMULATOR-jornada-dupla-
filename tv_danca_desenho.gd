extends Node3D
## K13 + K26 + K23 (Lista 3, Onda 2): TV com programacao,
## dancar junto e desenho na geladeira. Modulo proprio,
## acoplamento cirurgico (documentado no README da onda):
## - fase_a_placeholders.setup cria e guarda (como a planta
##   K27); save entra por fase_a.estado_save()["tv_danca_
##   desenho"].
## - main.gd: 1 linha na suite (testar()) + ajuda (tecla M).
## - logica_dia.gd: ZERO edicao. Le hora/nec. dos dicionarios
##   publicos (hora_min, mae, filho_nec, feito_dia,
##   momento_bom) e aplica efeitos neles; sem logica ativa
##   (menu/suite) tudo vira so visual, sem quebrar.
##
## K13: slides PNG gerados por codigo (atlas 512x576, ~30 KB,
## 2 quadros x 4 programas; gerador em
## your_files/mainha-debug-visual/onda2/tv-danca-desenho/
## scripts/). UM quad + UM material na frente da TelaTV do
## casa_interativa; quadro/programa trocam por uv1_offset.
## Programacao pela hora do dia: desenho de manha, musical
## no fim da manha e da tarde, jornal no almoco e a noite;
## propaganda do Mercadao entra 7 s a cada 47 s de TV ligada.
## Liga/desliga continua so com o controle na mao (K14, regra
## do casa_interativa intacta). Filho acordado e ativo vai
## sentar no sofa pra assistir (sentar_em existente) e
## levanta quando a TV desliga.
##
## K26: TV ligada + filho perto = prompt "M - dancar junto".
## 1 min de danca procedural sobre os gestos que ja existem
## (mae feliz/confiante, filho gesto_feliz/pular) + balanco
## do Modelo dos dois (sem objeto novo, sem animacao nova).
## Sem musica gerada: removida em 2026-12-28 a pedido do
## Lukas (so ficam os sons que ele colocou). Conta como interacao
## forte: atencao/tedio dele caem ao longo do minuto,
## estresse dela alivia, energia cobra um pouco. Beneficio
## cheio 1x/dia (depois danca igual, rende 1/4: anti-farm).
## M de novo, mover pra longe ou desligar a TV interrompe
## com o beneficio proporcional ao tempo dancado.
##
## K23: de tempos em tempos (brincadeira: tedio alto encurta
## o intervalo; ajuste 2026-12-28: o estresse dela tambem --
## alto = desenho novo mais seguido, baixo = demora mais,
## indicativo diegetico sem HUD/nota) o filho desenha
## sentado no sofa -- folha na
## mesa de centro ganhando o desenho -- e o desenho vai pra
## porta da geladeira: <= 8 quads num atlas pequeno
## (768x384, ~84 KB), filhos do pivo da porta (abrem/movem
## com ela). Cheio, o mais antigo sai (memoria gira).
## 2026-12-28: Lukas aprovou a sequencia de rabiscos que
## conta os fatos de forma ambigua (Lista 4 T2.4, roteiro em
## your_files/mainha-roteiro-desenhos/) e mandou substituir
## os desenhos genericos por ela, mais rabiscadinha. Celulas:
## familia inteira, mae grande, tres pratos, papai dormindo,
## caixa verde, cadeira vazia, prato do filho, sol -- leitura
## inocente na primeira vista, pista na segunda; nenhum
## rotulo no jogo entrega o plot.
## T2.4 + desenho por % (pedido do Lukas 2026-12-29):
## ordem/ritmo como PROPOSTA AJUSTAVEL (nao e canone;
## numeros nas constantes abaixo). Cursor sequencial
## 0->7 persistido: tema NOVO so na ordem, liberado por
## marco de estresse % (0/25/40/55/70/82/92/100; o sol
## so fecha em 100% e emite desenho_final_100), caps de
## novos/dia por faixa (1/2/3), teto 3 folhas/dia, cap 8
## na porta e protecao da primeira hora real (so familia;
## tempo ativo desconhecido = protecao ligada). O timer
## tambem acelera com o estresse (340s->85s). Livro (K19),
## danca e TV nao furam a fila nem injetam tema tardio:
## geram no maximo REPETICAO inocente de tema ja descoberto
## (cap 2/dia, sem repetir o mesmo em seguida), sem avancar
## o cursor. Teto de 8 na porta mantido (mais antiga sai;
## forma de abrir espaco segue decisao do Lukas em A/B).
## Sem HUD de pistas: quem le e a porta da geladeira.

signal programa_mudou(programa: String)
signal danca_terminou(segundos: float, completa: bool)
signal desenho_colado(indice: int, total: int)
## Ultimo tema (sol) colado com estresse em 100%: o
## marco visual do gatilho -- a logica dispara o
## Final 1 na hora (Lukas 2026-12-30; ver logica_dia).
## O sol e suficiente, nao necessario: estresse vivo
## em 100% dispara mesmo se a sequencia nao chegou
## nele ainda (ordem dos desenhos nao muda).
signal desenho_final_100(dia: int)

const TEX_SLIDES := "res://assets/tv_desenho/slides_tv.png"
const TEX_DESENHOS := \
    "res://assets/tv_desenho/desenhos_geladeira.png"
## Linha de cada programa no atlas (quadro = coluna).
const LINHA_PROGRAMA := {"desenho": 0, "musical": 1,
    "jornal": 2, "propaganda": 3}
const ROTULO_PROGRAMA := {"desenho": "desenho da manhã",
    "musical": "programa musical", "jornal": "jornal",
    "propaganda": "propaganda do Mercadão"}
const QUADRO_SEG := 0.8        # troca de quadro do slide
const PROPAGANDA_CICLO := 47.0 # propaganda a cada 47 s...
const PROPAGANDA_SEG := 7.0    # ...durando 7 s
const DANCA_SEG := 60.0        # K26: 1 minuto
const DANCA_ALCANCE := 2.3     # mae-filho p/ prompt/comecar
const DESENHO_MAX := 8         # K23: <= 8 quads na porta
const DESENHO_SEG := 14.0      # tempo desenhando no sofa
## K23 ajuste (2026-12-28, decisao do Lukas): frequencia de
## desenho novo ligada ao estresse dela -- alto aparece mais
## seguido, baixo demora mais. Desenho inicial ajustavel no
## playtest (nao e cânone de ritmo): intervalo entre desenhos
## por ancoras de estresse (0-100 da logica), interpolado.
## O timer conta em segundos-base e a velocidade da contagem
## escala pela razao base/intervalo, entao o estresse de
## AGORA ja acelera/freia a espera em curso (sem estado novo
## no save: o timer nunca foi salvo).
const DESENHO_INTERVALO := 170.0  # base = estresse de referencia
const DESENHO_ESTRESSE_REFERENCIA := 50.0
const DESENHO_INTERVALO_ESTRESSE_MIN := 340.0  # estresse 0: demora ~2x
const DESENHO_INTERVALO_ESTRESSE_MAX := 85.0   # estresse 100: ~2x mais seguido
const DESENHO_PRIMEIRO_SEG := 90.0  # primeiro desenho nao demora
## T2.4: janela narrativa dos temas novos (PROPOSTA
## AJUSTAVEL, nao canone -- mapa T0.2 sec. 3.2). Semana
## minima de cada tema da sequencia 0..7: familia sem. 1,
## mae grande sem. 2, tres pratos/papai sem. 3, caixa verde
## sem. 4, cadeira/prato do filho sem. 5, sol sem. 6 (o
## ultimo nunca cedo, nunca na mesma semana do tema 6).
## Dentro da janela quem manda e o timer x estresse acima:
## estresse alto cola o tema liberado cedo no dia, baixo
## atrasa (pode escorregar pro dia seguinte), sem furar.
const DESENHO_T24_SEMANA_MINIMA := [1, 2, 3, 3, 4, 5, 5, 6]
const DESENHO_T24_MAX_NOVOS_DIA := 1     # base (estresse baixo)
const DESENHO_T24_MAX_NOVOS_SEMANA := 2  # base (estresse baixo)
const DESENHO_T24_MAX_REPETICOES_DIA := 2
## Desenho por % de estresse (pedido do Lukas,
## 2026-12-29): tema novo libera por marco crescente
## de estresse dela; o ultimo (sol) so fecha em 100%.
## Substitui a semana minima como porta principal (a
## ordem sequencial e a protecao da 1a hora ficam).
## Frequencia acompanha: timer 340s->85s (acima) +
## caps de temas novos por faixa de estresse abaixo,
## com teto total de 4 folhas/dia e cap 8 na porta
## (sem saturar). Correcao do Lukas (2026-12-30):
## 100% de estresse dispara o Final 1 a qualquer
## momento; o sinal desenho_final_100 e o marco
## visual desse gatilho na logica.
const DESENHO_MARCOS_ESTRESSE := [0.0, 25.0, 40.0,
    55.0, 70.0, 82.0, 92.0, 100.0]
const DESENHO_MAX_TOTAL_DIA := 4
const DESENHO_T24_PROTECAO_SEG := 3600.0  # 1a hora real
## S3 (Lukas 2026-12-30, "so vi 1 desenho"): a protecao
## da 1a hora real bloqueava TODO tema novo alem da
## familia e o cap era 1 novo/dia abaixo de 55% -- em
## sessao de teste (build nova comeca do zero) a porta
## ficava com 1 folha e a sequencia nunca aparecia.
## Correcao: marco de estresse cruzado e a propria
## porta (protecao so segura injecao do livro), caps
## sobem um degrau e, com marco pendente, o timer anda
## 3x (o desenho seguinte aparece minutos depois de
## cruzar o marco, nao no dia seguinte).
## Timer disparou mas a janela/motivo recusou: tenta de novo
## em breve (segundos-base, ainda escalado pelo estresse),
## sem esperar o intervalo cheio (gap 7 da auditoria T0.1).
const DESENHO_T24_RETRY_SEG := 75.0
## Posicoes dos desenhos na porta (filhos do pivo: porta
## x -0,838..-0,012, y -0,625..0,625, face externa z +0,02;
## puxador em x -0,789 fica livre). Grade 4x2 tortinha.
const POS_DESENHOS := [
    Vector3(-0.62, 0.38, 0.024), Vector3(-0.44, 0.42, 0.024),
    Vector3(-0.26, 0.37, 0.024), Vector3(-0.10, 0.41, 0.024),
    Vector3(-0.60, 0.12, 0.024), Vector3(-0.43, 0.09, 0.024),
    Vector3(-0.25, 0.13, 0.024), Vector3(-0.09, 0.10, 0.024)]
const GIRO_DESENHOS := [0.05, -0.04, 0.03, -0.06,
    -0.03, 0.05, -0.05, 0.04]
## Tema do desenho -> celula do atlas (sequencia aprovada
## 2026-12-28; apelidos antigos do K19 no fim).
const TEMA_DESENHO := {"familia": 0, "mae_grande": 1,
    "tres_pratos": 2, "papai_dormindo": 3, "caixa_verde": 4,
    "cadeira_vazia": 5, "prato_do_filho": 6, "sol": 7,
    "casa": 0, "gato": 0, "arvore": 0, "taxi": 4,
    "peixe": 2, "foguete": 7, "bolo": 5}

var _main
var _jogador: CharacterBody3D
var _filho: CharacterBody3D
var _slide: MeshInstance3D
var _slide_mat: StandardMaterial3D
var _tv_ligada := false
var _tv_t := 0.0
var _quadro_t := 0.0
var _quadro := 0
var _programa := ""
var _programa_forcado := ""
var _assistindo := false      # filho sentado por causa da TV
var _assistir_t := -1.0       # espera p/ mandar sentar
var _prompt: Label
var _prompt_t := 0.0
# danca (K26)
var _dancando := false
var _danca_t := 0.0
var _danca_dia := -1          # dia do beneficio cheio
var _danca_fator := 1.0       # 1 cheio, 0,25 repetida no dia
var _base_mae := Transform3D.IDENTITY
var _base_filho := Transform3D.IDENTITY
var _base_pos_mae := Vector3.ZERO
var _gesto_t := 0.0
var _danca_movendo_t := 0.0
# desenho (K23)
var _desenhos: Array = []     # indices do atlas, ordem colada
var _desenhos_dias: Array = []  # K38: dia de cada desenho (0 = sem data, save antigo)
var _quads_desenho: Array = []
var _desenho_mat: StandardMaterial3D
var _folha: MeshInstance3D
var _folha_mat: StandardMaterial3D
var _desenhando_t := -1.0
var _desenho_indice := 0
var _desenho_sentado := false
var _desenho_timer := DESENHO_PRIMEIRO_SEG
var _tema_livro := ""
var _viu_desenho_hoje := false
var _dancou_hoje := false
var _dia_visto := -1
# T2.4: cursor da sequencia + contadores da janela. Tudo
# persiste no estado_save() do modulo (fase_a ja repassa o
# dicionario inteiro; nenhum campo novo fora daqui).
var _cursor_tema := 0          # proximo tema novo (0..7)
var _temas_descobertos := 0    # bitmask dos temas ja colados
var _ultimo_tema_novo_dia := 0 # dia do ultimo tema novo
var _semana_contagem := 0      # semana de _temas_novos_semana
var _temas_novos_semana := 0
var _semana_tema6 := 0         # semana em que o tema 6 colou
var _repeticao_dia := 0        # dia de _repeticoes_dia
var _repeticoes_dia := 0
var _novos_dia_contagem := 0   # dia de _novos_no_dia
var _novos_no_dia := 0
var _total_dia_contagem := 0   # dia de _total_no_dia
var _total_no_dia := 0
var _desenho_100_dia := 0      # dia em que o sol fechou a 100%
var _ultimo_desenho_estresse := -1.0
# decisao pendente entre desenhar_agora() e concluir/cancelar
var _desenho_novo_pendente := false
var _desenho_dia_pendente := 0
var _desenho_semana_pendente := 1
var _desenho_consumir_livro := false


func setup(main) -> void:
    _main = main
    _jogador = main._jogador
    _filho = main._filho
    _criar_slide_tv()
    _criar_desenhos_geladeira()
    _criar_folha()
    _criar_prompt()
    _atualizar_slide(true)


func _logica():
    return _main._logica if _main else null


func _hora_min() -> float:
    var logica = _logica()
    if logica and logica.ativo:
        return float(logica.hora_min)
    return 480.0  # sem dia rodando: manha (desenho)


## Programacao por horario (minutos do dia). Propaganda e
## insercao por tempo de TV ligada, fora desta grade.
func programa_para_hora(hora_min: float) -> String:
    if hora_min < 600.0:
        return "desenho"      # ate 10:00
    if hora_min < 690.0:
        return "musical"      # 10:00-11:30
    if hora_min < 780.0:
        return "jornal"       # 11:30-13:00
    if hora_min < 1020.0:
        return "desenho"      # tarde
    if hora_min < 1140.0:
        return "musical"      # 17:00-19:00
    return "jornal"           # noite


func programa_atual() -> String:
    return _programa if _tv_ligada else "desligada"


## Teste/screenshot: forca um programa ("" volta pra grade).
func forcar_programa(programa: String) -> void:
    _programa_forcado = programa
    _atualizar_slide(true)


# ---------- construcao (quads leves, sem sombra) ----------

## Quad com UV de celula de atlas. Eixos: u ao longo de
## eixo_u, v de cima p/ baixo; normal = u x -v... o chamador
## passa os eixos ja orientados p/ normal sair da tela/porta.
func _quad(largura: float, altura: float, eixo_u: Vector3,
        eixo_v: Vector3, uv_celula: Rect2) -> ArrayMesh:
    var u := eixo_u * (largura * 0.5)
    var v := eixo_v * (altura * 0.5)
    # cantos: esq-cima, dir-cima, dir-baixo, esq-baixo
    var cantos := [-u + v, u + v, u - v, -u - v]
    var uvs := [uv_celula.position,
        uv_celula.position + Vector2(uv_celula.size.x, 0),
        uv_celula.position + uv_celula.size,
        uv_celula.position + Vector2(0, uv_celula.size.y)]
    var normal := eixo_u.cross(eixo_v).normalized()
    var verts := PackedVector3Array()
    var normais := PackedVector3Array()
    var uv := PackedVector2Array()
    # Godot: face frontal e horaria vista de frente
    for i in [0, 1, 2, 0, 2, 3]:
        verts.append(cantos[i])
        normais.append(normal)
        uv.append(uvs[i])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normais
    arrays[Mesh.ARRAY_TEX_UV] = uv
    var malha := ArrayMesh.new()
    malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
        arrays)
    return malha


func _material_textura(caminho: String,
        emissao: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    var tex: Texture2D = load(caminho)
    m.albedo_texture = tex
    m.roughness = 0.85
    if emissao > 0.0:
        m.emission_enabled = true
        m.emission = Color.WHITE
        m.emission_texture = tex
        m.emission_energy_multiplier = emissao
    return m


## K13: quad na frente da TelaTV (rack local: tela x
## 0,122..0,134, centro y 1,16, largura z 1,50; face p/ o
## sofa e -X). Nome com prefixo TelaTV: a fusao da leveza
## pula (mesmo cuidado do painel original). 2 tris.
func _criar_slide_tv() -> void:
    if not _main._pecas.has("rack_tv"):
        return
    var rack: Node3D = _main._pecas["rack_tv"]["no"]
    _slide_mat = _material_textura(TEX_SLIDES, 0.85)
    # tela acesa le sem depender da luz do comodo
    _slide_mat.shading_mode = \
        BaseMaterial3D.SHADING_MODE_UNSHADED
    _slide_mat.uv1_scale = Vector3(0.5, 0.25, 1.0)
    _slide = MeshInstance3D.new()
    _slide.name = "TelaTVSlidesK13"
    # u p/ +Z (direita de quem olha do sofa), v p/ +Y:
    # normal u x v = -X, saindo da tela
    _slide.mesh = _quad(1.44, 0.81, Vector3(0, 0, 1),
        Vector3(0, 1, 0), Rect2(0, 0, 1, 1))
    _slide.material_override = _slide_mat
    _slide.position = Vector3(0.118, 1.16, 0.0)
    _slide.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _slide.visible = false
    rack.add_child(_slide)


## K23: 8 quads filhos do pivo da porta da geladeira (abrem,
## movem e somem com a peca). Raiz "Corpo*": a fusao dos
## articulados pula. UV de cada quad = celula do atlas, entao
## 1 material p/ todos. Nascem invisiveis; colar mostra.
func _criar_desenhos_geladeira() -> void:
    if not _main._pecas.has("geladeira"):
        return
    var gel: Node3D = _main._pecas["geladeira"]["no"]
    var pivo := _achar(gel, "Pivo_Porta_Geladeira")
    if pivo == null:
        return
    _desenho_mat = _material_textura(TEX_DESENHOS, 0.0)
    var raiz := Node3D.new()
    raiz.name = "CorpoDesenhosGeladeira"
    pivo.add_child(raiz)
    for i in DESENHO_MAX:
        var quad := MeshInstance3D.new()
        quad.name = "DesenhoGeladeira%d" % i
        quad.material_override = _desenho_mat
        quad.position = POS_DESENHOS[i]
        quad.rotation.z = GIRO_DESENHOS[i]
        quad.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        quad.visible = false
        raiz.add_child(quad)
        _quads_desenho.append(quad)


## Folha na mesa de centro enquanto ele desenha (K23): o
## desenho "nasce" nela e depois vai pra geladeira.
func _criar_folha() -> void:
    _folha_mat = _material_textura(TEX_DESENHOS, 0.0)
    _folha = MeshInstance3D.new()
    _folha.name = "CorpoFolhaDesenho"
    _folha.material_override = _folha_mat
    _folha.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _folha.visible = false
    if _main._pecas.has("mesa_centro"):
        var mesa: Node3D = _main._pecas["mesa_centro"]["no"]
        # tampo local 0,462; folha deitada, levemente torta
        _folha.position = Vector3(0.02, 0.472, 0.05)
        _folha.rotation.y = 0.18
        mesa.add_child(_folha)
    else:
        add_child(_folha)


func _uv_desenho(indice: int) -> Rect2:
    return Rect2((indice % 4) * 0.25, (indice / 4) * 0.5,
        0.25, 0.5)


func _aplicar_desenhos() -> void:
    for i in _quads_desenho.size():
        var quad := _quads_desenho[i] as MeshInstance3D
        if i < _desenhos.size():
            var indice := int(_desenhos[i])
            quad.mesh = _quad(0.165, 0.165, Vector3(1, 0, 0),
                Vector3(0, 1, 0), _uv_desenho(indice))
            quad.visible = true
        else:
            quad.visible = false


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


# ---------- processo: TV, assistir, desenho, danca ----------

func _process(delta: float) -> void:
    var logica = _logica()
    if logica and logica.ativo and int(logica.dia) != _dia_visto:
        _dia_visto = int(logica.dia)
        _viu_desenho_hoje = false
        _dancou_hoje = false
    var ligada: bool = _main._casa != null \
        and _main._casa.esta_ligado("sala_tv")
    if ligada != _tv_ligada:
        _tv_ligada = ligada
        _tv_t = 0.0
        _quadro = 0
        if ligada:
            _assistir_t = 1.0
            _atualizar_slide(true)
            _main._avisar("TV ligada — %s" \
                % ROTULO_PROGRAMA.get(_programa, _programa))
        else:
            _programa = ""
            if _slide:
                _slide.visible = false
            if _dancando:
                parar_danca(false)
            if _assistindo and _filho:
                _filho.encerrar_sentar()
            _assistindo = false
            _assistir_t = -1.0
    if _tv_ligada:
        _tv_t += delta
        _quadro_t += delta
        if _quadro_t >= QUADRO_SEG:
            _quadro_t = 0.0
            _quadro = 1 - _quadro
            _atualizar_slide()
        _atualizar_slide()
        if _assistir_t > 0.0:
            _assistir_t -= delta
            if _assistir_t <= 0.0:
                _mandar_assistir()
    _processar_desenho(delta)
    if _dancando:
        _avancar_danca(delta)
        # tentar andar interrompe (beneficio proporcional);
        # deriva de fisica/colisao nao conta, so input
        var andando := Input.is_action_pressed("mover_frente") \
            or Input.is_action_pressed("mover_tras") \
            or Input.is_action_pressed("mover_esquerda") \
            or Input.is_action_pressed("mover_direita")
        _danca_movendo_t = _danca_movendo_t + delta \
            if andando else 0.0
        if _danca_movendo_t > 0.35:
            parar_danca(false)
    _prompt_t -= delta
    if _prompt_t <= 0.0:
        _prompt_t = 0.25
        _atualizar_prompt()


func _programa_da_grade() -> String:
    if _programa_forcado != "":
        return _programa_forcado
    if _dancando:
        return "musical"  # ela pos no musical p/ dancar
    if fmod(_tv_t, PROPAGANDA_CICLO) \
            >= PROPAGANDA_CICLO - PROPAGANDA_SEG:
        return "propaganda"
    return programa_para_hora(_hora_min())


func _atualizar_slide(forcar := false) -> void:
    if _slide == null:
        return
    _slide.visible = _tv_ligada
    if not _tv_ligada:
        return
    var programa := _programa_da_grade()
    if programa != _programa or forcar:
        if programa != _programa and _programa != "":
            _main._avisar("Na TV: %s" \
                % ROTULO_PROGRAMA.get(programa, programa))
        _programa = programa
        if programa == "desenho":
            _viu_desenho_hoje = true
        programa_mudou.emit(programa)
    var linha := int(LINHA_PROGRAMA.get(_programa, 0))
    _slide_mat.uv1_offset = Vector3(_quadro * 0.5,
        linha * 0.25, 0.0)


## Filho assiste sentado: so com ele ativo/acordado, sofa
## livre e sem desenho/danca em curso. sentar_em ja cuida de
## rota, assento ocupado e espera em pe sem assento.
func _mandar_assistir() -> void:
    if not _tv_ligada or _filho == null or not _filho.ativo \
            or _filho.esta_dormindo() or _dancando \
            or _desenhando_t >= 0.0 \
            or _main._sentado_em == "sofa" \
            or _filho.sentado_em != "":
        return
    var logica = _logica()
    if logica and logica.no_colo():
        return
    if _filho.sentar_em("sofa", 50.0):
        _assistindo = true
        _filho.set_expressao(&"feliz")


func _criar_prompt() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 2
    add_child(camada)
    _prompt = Label.new()
    _prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _prompt.position = Vector2(-320, -238)
    _prompt.size = Vector2(640, 28)
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.add_theme_font_size_override("font_size", 17)
    _prompt.add_theme_color_override("font_color",
        Color(1.0, 0.85, 0.55))
    _prompt.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.85))
    _prompt.add_theme_constant_override("shadow_offset_x", 2)
    _prompt.add_theme_constant_override("shadow_offset_y", 2)
    _prompt.visible = false
    camada.add_child(_prompt)


func _pode_dancar() -> bool:
    if not _tv_ligada or _filho == null or not _filho.ativo \
            or _filho.esta_dormindo() or _desenhando_t >= 0.0:
        return false
    if _main._sentado_em != "" or _main._deitada_em != "" \
            or _main._item_na_mao() != "":
        return false
    var logica = _logica()
    if logica and logica.ativo:
        if logica.estado != "dia" or logica.no_colo():
            return false
    elif _main.has_meta("modo_menu") \
            and bool(_main.get_meta("modo_menu")):
        return false
    var d := _jogador.global_position.distance_to(
        _filho.global_position)
    return d <= DANCA_ALCANCE


func _atualizar_prompt() -> void:
    if _prompt == null:
        return
    if _dancando:
        _prompt.text = "Dançando junto… %d s (M para)" \
            % int(ceil(DANCA_SEG - _danca_t))
        _prompt.visible = true
    elif _pode_dancar():
        _prompt.text = "M — dançar junto (1 min de música)"
        _prompt.visible = true
    else:
        _prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed
            and not event.echo):
        return
    if (event as InputEventKey).keycode != KEY_M:
        return
    if _main._pausa and _main._pausa.visible:
        return
    if _main._inventario and _main._inventario.visible:
        return
    if _main.get("_celular_interativo"):
        return
    if _dancando:
        parar_danca(false)
    elif _pode_dancar():
        iniciar_danca()


# ---------- K26: dancar junto por 1 minuto ----------

func dancando() -> bool:
    return _dancando


func iniciar_danca() -> bool:
    if _dancando or _filho == null:
        return false
    if _assistindo:
        _filho.encerrar_sentar()
        _assistindo = false
    _filho.esperar_no_lugar()
    # de frente um pro outro
    var d := _filho.global_position - _jogador.global_position
    d.y = 0.0
    if d.length() > 0.05:
        _jogador.rotation.y = atan2(-d.x, -d.z)
        _filho.rotation.y = atan2(d.x, d.z)
    _base_mae = _jogador.modelo.transform
    _base_filho = _filho.modelo.transform
    _base_pos_mae = _jogador.global_position
    _dancando = true
    _danca_t = 0.0
    _danca_movendo_t = 0.0
    _gesto_t = 0.0
    var logica = _logica()
    var dia := int(logica.dia) if logica and logica.ativo else -1
    _danca_fator = 0.25 if dia >= 0 and dia == _danca_dia \
        else 1.0
    if dia >= 0:
        _danca_dia = dia
    _dancou_hoje = true
    _jogador.set_expressao(&"feliz")
    _filho.set_expressao(&"rindo")
    _atualizar_slide(true)
    _main._avisar("Dançando junto na sala!")
    _atualizar_prompt()
    return true


func parar_danca(completa: bool) -> void:
    if not _dancando:
        return
    _dancando = false
    _jogador.modelo.transform = _base_mae
    _filho.modelo.transform = _base_filho
    _jogador.parar_animacao()
    _filho.parar_animacao()
    _filho.sair_da_espera()
    if _filho.ativo and not _filho.esta_dormindo():
        _filho.iniciar_ronda(1)
    var logica = _logica()
    if logica and logica.ativo and _danca_t >= 20.0:
        logica.momento_bom = "dançaram juntos na sala"
        if "dançou com o filho" not in logica.feito_dia:
            logica.feito_dia.append("dançou com o filho")
    _main._avisar("Dançaram um minuto inteiro — ele amou!"
        if completa else "Pararam de dançar")
    danca_terminou.emit(_danca_t, completa)
    _atualizar_slide(true)
    _atualizar_prompt()


## Balanco procedural + gestos existentes + efeitos ao longo
## do minuto (interromper rende proporcional). Chamado pelo
## _process e pelos testes (avancar de uma vez).
func _avancar_danca(delta: float) -> void:
    if not _dancando:
        return
    _danca_t += delta
    var t := _danca_t
    var batida := TAU * 1.7  # ~102 bpm, passo de crianca
    var pulo_mae := absf(sin(t * batida)) * 0.06
    var pulo_filho := absf(sin(t * batida + 0.5)) * 0.09
    var balanco := sin(t * batida * 0.5)
    var mae := _base_mae
    mae.origin += Vector3(balanco * 0.05, pulo_mae, 0.0)
    _jogador.modelo.transform = mae.rotated_local(
        Vector3.FORWARD, balanco * 0.10).rotated_local(
        Vector3.UP, balanco * 0.16)
    var filho := _base_filho
    filho.origin += Vector3(-balanco * 0.06, pulo_filho, 0.0)
    _filho.modelo.transform = filho.rotated_local(
        Vector3.FORWARD, -balanco * 0.14).rotated_local(
        Vector3.UP, -balanco * 0.20)
    _gesto_t -= delta
    if _gesto_t <= 0.0:
        _gesto_t = 3.6
        var vez := int(t / 3.6) % 2 == 0
        # animacoes novas da mae (agente B): so chama se
        # o mae.glb tiver; sem elas, fallback atual
        # feliz/confiante + balanco procedural acima
        if vez and _mae_tem_anim(&"danca_belly"):
            _jogador.tocar_animacao(&"danca_belly")
        elif not vez and _mae_tem_anim(&"danca_silly"):
            _jogador.tocar_animacao(&"danca_silly")
        else:
            _jogador.tocar_animacao(
                &"feliz" if vez else &"confiante")
        _filho.tocar_animacao(
            &"gesto_feliz" if vez else &"pular")
    var logica = _logica()
    if logica and logica.ativo and logica.estado == "dia":
        var f := _danca_fator * delta / DANCA_SEG
        logica.filho_nec["atencao"] = clampf(
            float(logica.filho_nec["atencao"]) - 38.0 * f,
            0.0, 100.0)
        if logica.has_method("registrar_atencao_filho"):
            logica.registrar_atencao_filho(38.0 * f, "danca")  # K17
        logica.filho_nec["tedio"] = clampf(
            float(logica.filho_nec["tedio"]) - 34.0 * f,
            0.0, 100.0)
        logica.mae["estresse"] = clampf(
            float(logica.mae["estresse"]) - 13.0 * f, 0.0, 100.0)
        logica.mae["energia"] = clampf(
            float(logica.mae["energia"]) - 3.0 * f, 0.0, 100.0)
        logica.descanso_real += delta * 0.5 * _danca_fator
    if _danca_t >= DANCA_SEG:
        parar_danca(true)



## A mae tem essa animacao no GLB? (has_animation no
## AnimationPlayer dela; ausente = fallback, sem erro)
func _mae_tem_anim(nome: StringName) -> bool:
    if _jogador == null:
        return false
    var pilha: Array = [_jogador]
    while not pilha.is_empty():
        var n: Node = pilha.pop_back()
        pilha.append_array(n.get_children())
        if n is AnimationPlayer:
            return (n as AnimationPlayer) \
                .has_animation(nome)
    return false

# ---------- K23: desenho na geladeira ----------

func desenhos() -> Array:
    return _desenhos.duplicate()


## K38: temas dos desenhos colados entre `inicio` e `fim`
## (dias da campanha, inclusivos). Desenho de save antigo
## nao tem data (dia 0) e nao finge ser desta semana; ele
## segue contando no total da porta (desenhos().size()).
## Rotulos inocentes p/ leitura do domingo (K38): descrevem
## o rabisco sem entregar a segunda leitura (Lista 4 T2.4).
const _TEMA_POR_INDICE := ["família", "mamãe grande",
    "três pratos", "papai dormindo", "caixa verde",
    "cadeira vazia", "prato do filho", "sol"]


func desenhos_da_semana(inicio: int, fim: int) -> Array:
    var temas: Array = []
    for i in _desenhos.size():
        var dia_desenho := int(_desenhos_dias[i]) \
            if i < _desenhos_dias.size() else 0
        if dia_desenho >= inicio and dia_desenho <= fim:
            temas.append(_TEMA_POR_INDICE[
                int(_desenhos[i]) % DESENHO_MAX])
    return temas


## Gancho K19: livro lido sugere o tema do proximo desenho
## (temas novos ou apelidos antigos de TEMA_DESENHO;
## "" limpa). T2.4: sugestao, nao ordem -- tema ainda nao
## descoberto pela sequencia NAO entra cedo (taxi/bolo/
## foguete nao injetam caixa verde/cadeira/sol); o pedido
## vira repeticao inocente de familia e e consumido. Tema
## ja descoberto pode repetir pelo livro.
func definir_tema_livro(tema: String) -> void:
    _tema_livro = tema


## Dia da campanha (logica.dia, publico). Sem logica ativa,
## 0 = sem data (fora da campanha o timer nem roda).
func _dia_atual() -> int:
    var logica = _logica()
    if logica and logica.ativo:
        return maxi(int(logica.dia), 0)
    return 0


## Semana da campanha, 1-based (dias 1-7 = semana 1; mesma
## conta de semana_rotina.semana_numero, sem acoplar).
func _semana_do_dia(dia: int) -> int:
    return (maxi(dia, 1) - 1) / 7 + 1


## Tempo ativo real de campanha em segundos (trava da 1a
## hora, T0.2 sec. 2). A logica ja acumula e persiste esse
## valor (T1.2); aqui so leitura, tolerante: acessor
## publico se o supervisor adicionar um, senao a variavel
## existente, senao -1 = desconhecido (protecao ligada).
func _tempo_ativo_campanha_s() -> float:
    var logica = _logica()
    if logica == null:
        return -1.0
    if logica.has_method("tempo_ativo_campanha"):
        return float(logica.tempo_ativo_campanha())
    var valor = logica.get("_tempo_ativo_campanha_s")
    if valor != null:
        return float(valor)
    return -1.0


## Protecao da primeira hora real: tempo desconhecido
## mantem a protecao ligada (fallback seguro).
func protecao_primeira_hora(tempo_ativo_s: float) -> bool:
    return tempo_ativo_s < 0.0 \
        or tempo_ativo_s < DESENHO_T24_PROTECAO_SEG


func _tema_descoberto(indice: int) -> bool:
    return (_temas_descobertos >> indice) & 1 == 1


func _novos_na_semana(semana: int) -> int:
    return _temas_novos_semana \
        if _semana_contagem == semana else 0


func _repeticoes_no_dia(dia: int) -> int:
    return _repeticoes_dia if _repeticao_dia == dia else 0


func _novos_hoje(dia: int) -> int:
    return _novos_no_dia if _novos_dia_contagem == dia else 0


func _total_hoje(dia: int) -> int:
    return _total_no_dia if _total_dia_contagem == dia else 0


## Marco de estresse (%) que libera o tema.
static func marco_estresse_tema(indice: int) -> float:
    return float(DESENHO_MARCOS_ESTRESSE[
        clampi(indice, 0, DESENHO_MAX - 1)])


## Caps de temas novos por faixa de estresse: a
## frequencia acompanha o estresse sem saturar a
## porta (teto total/dia + cap 8 mandam por cima).
static func cap_novos_dia(estresse: float) -> int:
    if estresse >= 90.0:
        return 4
    if estresse >= 55.0:
        return 3
    return 2  # S3: era 1 (sequencia invisivel)


# sem cap semanal: os marcos de % + cap/dia + teto
# total/dia ja impedem saturar; cap semanal antigo
# travava a sequencia justamente com estresse alto


## T2.4: decide o proximo desenho. Puro em relacao ao mundo
## (so le o estado do modulo): quem chama passa dia/semana/
## tempo ativo, o que deixa o check isolado simular semanas
## inteiras. Retorna {indice (-1 = nenhum desenho agora),
## novo, consumir_livro, motivo}. Nao altera estado: o
## commit e registrar_desenho_colado(), so quando a folha
## cola de verdade (cancelar nao avanca cursor nem gasta
## cap nem consome o pedido do livro).
##
## Ordem de prioridade (decisao documentada no relatorio):
## 1. Tema NOVO liberado pelo marco de estresse % (cursor,
##    caps por faixa, teto/dia, protecao da 1a hora) cola
##    primeiro -- livro/danca/TV nao atrasam a historia.
## 2. Senao, REPETICAO inocente com motivo (livro de tema ja
##    descoberto, dancou hoje, viu desenho hoje), cap 2/dia
##    e sem repetir o mesmo tema em seguida. Nao avanca o
##    cursor. Na protecao, repeticao e sempre familia.
## 3. Sem janela e sem motivo: nenhum desenho neste tick.
##    Sob estresse alto sustentado isso e o que impede a
##    porta de virar papel de parede girando: no maximo
##    1 folha nova + 2 repeticoes por dia, teto de 8 sempre.
func decidir_tema_desenho(dia: int, semana: int,
        tempo_ativo_s: float,
        estresse := -1.0) -> Dictionary:
    var protecao := protecao_primeira_hora(tempo_ativo_s)
    var cursor := _cursor_tema % DESENHO_MAX
    var stress := estresse if estresse >= 0.0 \
        else _estresse_atual()
    # porta por %: marco do tema + caps da faixa +
    # teto total do dia. S3: protecao da 1a hora NAO
    # bloqueia tema novo liberado por marco (era o que
    # prendia a porta em 1 desenho); ela segue valendo
    # p/ injecao do livro, abaixo.
    var janela_aberta := stress \
            >= marco_estresse_tema(cursor) \
        and _novos_hoje(dia) < cap_novos_dia(stress) \
        and _total_hoje(dia) < DESENHO_MAX_TOTAL_DIA
    if janela_aberta:
        return {"indice": cursor, "novo": true,
            "consumir_livro": false,
            "motivo": "tema_novo_pct_%d" % int(stress),
            "marco": marco_estresse_tema(cursor),
            "estresse": stress}
    if _repeticoes_no_dia(dia) \
            >= DESENHO_T24_MAX_REPETICOES_DIA \
            or _total_hoje(dia) >= DESENHO_MAX_TOTAL_DIA:
        return {"indice": -1, "novo": false,
            "consumir_livro": false,
            "motivo": "teto_repeticoes_dia"}
    var indice := -1
    var consumir_livro := false
    var motivo := "sem_motivo"
    if TEMA_DESENHO.has(_tema_livro):
        var pedido := int(TEMA_DESENHO[_tema_livro])
        consumir_livro = true
        if protecao or not _tema_descoberto(pedido):
            indice = 0  # familia: livro nao injeta tema tardio
            motivo = "livro_convertido_familia"
        else:
            indice = pedido
            motivo = "livro_repeticao"
    elif _dancou_hoje or _viu_desenho_hoje:
        indice = 0
        motivo = "danca_ou_tv_familia"
    if indice < 0:
        return {"indice": -1, "novo": false,
            "consumir_livro": false, "motivo": motivo}
    var ultimo := int(_desenhos[_desenhos.size() - 1]) \
        if not _desenhos.is_empty() else -1
    if indice == ultimo:
        if indice != 0:
            indice = 0  # anti-igual-seguida: cai pra familia
            motivo += "_anti_igual"
        else:
            return {"indice": -1, "novo": false,
                "consumir_livro": false,
                "motivo": "anti_parede_familia"}
    return {"indice": indice, "novo": false,
        "consumir_livro": consumir_livro, "motivo": motivo}


## Commit de um desenho colado na porta: avanca cursor/caps
## da janela (tema novo) ou o cap de repeticoes. Chamado
## por _concluir_desenho() e pelo caminho direto de
## adicionar_desenho(-1); desenho cancelado nao chama.
func registrar_desenho_colado(indice: int, novo: bool,
        dia: int, semana: int,
        estresse := -1.0) -> void:
    indice = indice % DESENHO_MAX
    _temas_descobertos |= 1 << indice
    if _total_dia_contagem != dia:
        _total_dia_contagem = dia
        _total_no_dia = 0
    _total_no_dia += 1
    if estresse >= 0.0:
        _ultimo_desenho_estresse = estresse
    if novo and _novos_dia_contagem != dia:
        _novos_dia_contagem = dia
        _novos_no_dia = 0
    if novo:
        _novos_no_dia += 1
    if novo and indice == DESENHO_MAX - 1 \
            and estresse >= 100.0:
        _desenho_100_dia = dia
        desenho_final_100.emit(dia)
    if novo:
        _cursor_tema = (indice + 1) % DESENHO_MAX
        _ultimo_tema_novo_dia = dia
        if _semana_contagem != semana:
            _semana_contagem = semana
            _temas_novos_semana = 0
        _temas_novos_semana += 1
        if indice == 6:
            _semana_tema6 = semana
    else:
        if _repeticao_dia != dia:
            _repeticao_dia = dia
            _repeticoes_dia = 0
        _repeticoes_dia += 1


## Cola um desenho na porta (cap 8: o mais antigo sai --
## forma de abrir espaco segue A/B do Lukas). Retorna o
## total colado. Indice explicito e caminho baixo (teste/
## concluir): nao mexe no cursor. Indice -1 decide pela
## janela T2.4 e registra; janela fechada sem motivo nao
## cola nada e retorna o total atual.
func adicionar_desenho(indice := -1) -> int:
    var registrar := false
    var novo := false
    var dia := _dia_atual()
    var semana := _semana_do_dia(dia)
    if indice < 0:
        var decisao := decidir_tema_desenho(dia, semana,
            _tempo_ativo_campanha_s())
        indice = int(decisao["indice"])
        if indice < 0:
            return _desenhos.size()
        novo = bool(decisao["novo"])
        registrar = true
        if bool(decisao["consumir_livro"]):
            _tema_livro = ""
    # K38: carimbo do dia da campanha (sem logica ativa,
    # 0 = sem data); arrays paralelos sempre do mesmo tamanho
    while _desenhos_dias.size() < _desenhos.size():
        _desenhos_dias.append(0)
    var logica = _logica()
    _desenhos.append(indice % DESENHO_MAX)
    _desenhos_dias.append(int(logica.dia)
        if logica and logica.ativo else 0)
    while _desenhos.size() > DESENHO_MAX:
        _desenhos.pop_front()
        if not _desenhos_dias.is_empty():
            _desenhos_dias.pop_front()
    _aplicar_desenhos()
    if registrar:
        registrar_desenho_colado(indice, novo, dia,
            semana, _estresse_atual())
    desenho_colado.emit(indice, _desenhos.size())
    return _desenhos.size()


## Comeca o evento de desenhar (timer da brincadeira ou
## teste). Ele senta no sofa se livre; senao desenha em pe
## onde esta (conversa). Folha na mesa de centro.
func desenhar_agora() -> bool:
    if _desenhando_t >= 0.0 or _dancando or _filho == null \
            or _filho.esta_dormindo():
        return false
    # T2.4: janela fechada e sem motivo de repeticao = ele
    # simplesmente nao desenha agora (sem aviso/HUD).
    var dia := _dia_atual()
    var semana := _semana_do_dia(dia)
    var decisao := decidir_tema_desenho(dia, semana,
        _tempo_ativo_campanha_s())
    if int(decisao["indice"]) < 0:
        return false
    _desenho_indice = int(decisao["indice"])
    _desenho_novo_pendente = bool(decisao["novo"])
    _desenho_dia_pendente = dia
    _desenho_semana_pendente = semana
    _desenho_consumir_livro = bool(decisao["consumir_livro"])
    _desenhando_t = DESENHO_SEG
    _desenho_sentado = false
    if _filho.ativo and _main._sentado_em != "sofa" \
            and _filho.sentado_em == "" \
            and _filho.sentar_em("sofa", DESENHO_SEG + 6.0):
        _desenho_sentado = true
        _assistindo = false
    elif _filho.ativo:
        _filho.esperar_no_lugar()
        _filho.tocar_animacao(&"conversa")
    _filho.set_expressao(&"feliz")
    if _folha:
        _folha.mesh = _quad(0.27, 0.27, Vector3(1, 0, 0),
            Vector3(0, 0, -1), _uv_desenho(_desenho_indice))
        _folha.visible = true
        _folha.scale = Vector3(0.25, 1.0, 0.25)
    _main._avisar("Ele está desenhando no sofá…")
    return true


func _concluir_desenho() -> void:
    _desenhando_t = -1.0
    if _folha:
        _folha.visible = false
    var total := adicionar_desenho(_desenho_indice)
    # T2.4: commit so com a folha colada (cancelar nao
    # avanca cursor, nao gasta cap, nao consome o livro)
    registrar_desenho_colado(_desenho_indice,
        _desenho_novo_pendente, _desenho_dia_pendente,
        _desenho_semana_pendente, _estresse_atual())
    if _desenho_consumir_livro:
        _tema_livro = ""
    _desenho_consumir_livro = false
    var logica = _logica()
    if logica and logica.ativo and logica.estado == "dia":
        logica.filho_nec["tedio"] = clampf(
            float(logica.filho_nec["tedio"]) - 18.0, 0.0, 100.0)
        logica.filho_nec["atencao"] = clampf(
            float(logica.filho_nec["atencao"]) - 10.0, 0.0, 100.0)
        if _jogador.global_position.distance_to(
                _filho.global_position) < 3.0:
            logica.mae["estresse"] = clampf(
                float(logica.mae["estresse"]) - 2.0, 0.0, 100.0)
            if logica.has_method("registrar_atencao_filho"):
                logica.registrar_atencao_filho(10.0, "desenho")  # K17
        if "desenho na geladeira" not in logica.feito_dia:
            logica.feito_dia.append("desenho na geladeira")
    _main._avisar("Desenho novo na geladeira (%d na porta)" \
        % total)
    if _desenho_sentado:
        _filho.encerrar_sentar()
    elif _filho.ativo:
        _filho.parar_animacao()
        _filho.sair_da_espera()
        _filho.iniciar_ronda(1)
    _desenho_sentado = false


func _cancelar_desenho() -> void:
    _desenhando_t = -1.0
    if _folha:
        _folha.visible = false
    _desenho_sentado = false
    _desenho_consumir_livro = false  # pedido do livro fica


## K23 ajuste: intervalo (s reais) entre desenhos novos para
## um estresse dado. Monotonico: estresse sobe, intervalo cai.
func intervalo_desenho_para_estresse(estresse: float) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    if e <= DESENHO_ESTRESSE_REFERENCIA:
        return lerpf(DESENHO_INTERVALO_ESTRESSE_MIN,
            DESENHO_INTERVALO,
            e / DESENHO_ESTRESSE_REFERENCIA)
    return lerpf(DESENHO_INTERVALO,
        DESENHO_INTERVALO_ESTRESSE_MAX,
        (e - DESENHO_ESTRESSE_REFERENCIA)
            / (100.0 - DESENHO_ESTRESSE_REFERENCIA))


## Estresse dela agora (so leitura do dicionario publico da
## logica; sem dia rodando, referencia = ritmo base).
func _estresse_atual() -> float:
    var logica = _logica()
    if logica and logica.ativo:
        return clampf(float(logica.mae.get("estresse",
            DESENHO_ESTRESSE_REFERENCIA)), 0.0, 100.0)
    return DESENHO_ESTRESSE_REFERENCIA


func intervalo_desenho_atual() -> float:
    return intervalo_desenho_para_estresse(_estresse_atual())


## Velocidade da contagem do timer (segundos-base por segundo
## real): tedio alto dele (regra que ja existia) x estresse
## dela. Estresse 100 = contagem 2x; estresse 0 = 0,5x.
func ritmo_desenho_para(estresse: float, tedio: float) -> float:
    var ritmo_tedio := 2.0 if tedio > 55.0 else 1.0
    return ritmo_tedio * DESENHO_INTERVALO \
        / intervalo_desenho_para_estresse(estresse)


## S3: marco do proximo tema ja cruzado pelo estresse
## atual? (cursor + marco; caps/dia nao entram: quem
## decide continua sendo decidir_tema_desenho)
func marco_pendente(estresse: float) -> bool:
    return estresse >= marco_estresse_tema(
        _cursor_tema % DESENHO_MAX)


func _processar_desenho(delta: float) -> void:
    if _desenhando_t >= 0.0:
        if _filho.esta_dormindo() or _dancando:
            _cancelar_desenho()
            return
        _desenhando_t -= delta
        if _folha and _folha.visible:
            # folha "ganha" o desenho ao longo do evento
            var feito := 1.0 - clampf(
                _desenhando_t / DESENHO_SEG, 0.0, 1.0)
            var e := 0.25 + 0.75 * feito
            _folha.scale = Vector3(e, 1.0, e)
        if _desenhando_t <= 0.0:
            _concluir_desenho()
        return
    # timer da brincadeira: so com o dia rodando e ele
    # acordado na area dele; tedio alto = desenha mais cedo
    var logica = _logica()
    if logica == null or not logica.ativo \
            or logica.estado != "dia" or _filho == null \
            or not _filho.ativo or _filho.esta_dormindo() \
            or _dancando or logica.no_colo():
        return
    var pos := _filho.global_position
    if pos.x > 4.5 or pos.x < 0.2:
        return  # fora da sala/cozinha ele nao desenha
    # K23 ajuste: tedio dele x estresse dela (alto = desenho
    # novo mais seguido; baixo = demora mais). Sem HUD/nota:
    # quem le e a porta da geladeira enchendo (teto de 8).
    # S3: marco cruzado = timer 3x (sequencia acompanha
    # o estresse subindo, em ordem, sem esperar o dia
    # seguinte); sem marco pendente, ritmo de sempre
    var mult_marco := 3.0 if marco_pendente(
        _estresse_atual()) else 1.0
    _desenho_timer -= delta * mult_marco \
        * ritmo_desenho_para(_estresse_atual(),
            float(logica.filho_nec["tedio"]))
    if _desenho_timer <= 0.0:
        # T2.4: o timer so propoe; a janela narrativa decide
        # se sai tema novo, repeticao ou nada. Recusou (janela
        # fechada/sem motivo), tenta de novo em breve -- o
        # estresse continua modulando a velocidade da espera
        # dentro da janela, sem fura-la.
        _desenho_timer = DESENHO_INTERVALO \
            if desenhar_agora() else DESENHO_T24_RETRY_SEG


# ---------- medidas / save ----------

func medidas() -> Dictionary:
    var tris := 0
    var visiveis := 0
    var pilha: Array = []
    if _slide:
        pilha.append(_slide)
    pilha.append_array(_quads_desenho)
    if _folha:
        pilha.append(_folha)
    for no in pilha:
        var mi := no as MeshInstance3D
        if mi and mi.visible and mi.mesh:
            visiveis += 1
            tris += 2
    return {"triangulos": tris, "quads_visiveis": visiveis,
        "programa": programa_atual(),
        "desenhos": _desenhos.size(),
        "dancando": _dancando}


func estado_save() -> Dictionary:
    var dias: Array = []
    for i in _desenhos.size():
        dias.append(int(_desenhos_dias[i])
            if i < _desenhos_dias.size() else 0)
    return {"desenhos": _desenhos.duplicate(),
        "desenhos_dias": dias,
        "danca_dia": _danca_dia,
        # T2.4: cursor/janela da sequencia (chaves novas no
        # dicionario do modulo; save antigo migra abaixo)
        "cursor_tema": _cursor_tema,
        "temas_descobertos": _temas_descobertos,
        "ultimo_tema_novo_dia": _ultimo_tema_novo_dia,
        "semana_contagem": _semana_contagem,
        "temas_novos_semana": _temas_novos_semana,
        "semana_tema6": _semana_tema6,
        "repeticao_dia": _repeticao_dia,
        "repeticoes_dia": _repeticoes_dia,
        "novos_dia_contagem": _novos_dia_contagem,
        "novos_no_dia": _novos_no_dia,
        "total_dia_contagem": _total_dia_contagem,
        "total_no_dia": _total_no_dia,
        "desenho_100_dia": _desenho_100_dia,
        "ultimo_desenho_estresse":
            _ultimo_desenho_estresse}


func aplicar_estado_save(dados: Dictionary) -> void:
    _desenhos.clear()
    _desenhos_dias.clear()
    # K38: save antigo sem desenhos_dias migra com dia 0
    # (sem data) p/ cada desenho que ja estava na porta
    var dias_salvos: Array = dados.get("desenhos_dias", [])
    var pos := 0
    for indice in dados.get("desenhos", []):
        _desenhos.append(int(indice) % DESENHO_MAX)
        _desenhos_dias.append(maxi(int(dias_salvos[pos]), 0)
            if pos < dias_salvos.size() else 0)
        pos += 1
    while _desenhos.size() > DESENHO_MAX:
        _desenhos.pop_front()
        if not _desenhos_dias.is_empty():
            _desenhos_dias.pop_front()
    _danca_dia = int(dados.get("danca_dia", -1))
    if dados.has("cursor_tema"):
        _cursor_tema = clampi(int(dados["cursor_tema"]),
            0, DESENHO_MAX - 1)
        _temas_descobertos = int(
            dados.get("temas_descobertos", 0)) & 0xFF
        _ultimo_tema_novo_dia = maxi(int(
            dados.get("ultimo_tema_novo_dia", 0)), 0)
        _semana_contagem = maxi(int(
            dados.get("semana_contagem", 0)), 0)
        _temas_novos_semana = clampi(int(
            dados.get("temas_novos_semana", 0)), 0, 4)
        _novos_dia_contagem = maxi(int(
            dados.get("novos_dia_contagem", 0)), 0)
        _novos_no_dia = clampi(int(
            dados.get("novos_no_dia", 0)), 0, 3)
        _total_dia_contagem = maxi(int(
            dados.get("total_dia_contagem", 0)), 0)
        _total_no_dia = clampi(int(
            dados.get("total_no_dia", 0)), 0,
            DESENHO_MAX_TOTAL_DIA)
        _desenho_100_dia = maxi(int(
            dados.get("desenho_100_dia", 0)), 0)
        _ultimo_desenho_estresse = float(
            dados.get("ultimo_desenho_estresse", -1.0))
        _semana_tema6 = maxi(int(
            dados.get("semana_tema6", 0)), 0)
        _repeticao_dia = maxi(int(
            dados.get("repeticao_dia", 0)), 0)
        _repeticoes_dia = clampi(int(
            dados.get("repeticoes_dia", 0)),
            0, DESENHO_T24_MAX_REPETICOES_DIA)
    else:
        _migrar_janela_t24()
    _aplicar_desenhos()


## T2.4 migracao de save anterior a janela: deriva o cursor
## do que ja estava na porta (maior tema colado + 1, girando)
## e os contadores das datas K38, sempre pelo lado seguro
## (contagem da semana cheia = tema novo so na semana
## seguinte; sem data = janela nasce do zero). Tema tardio
## que o livro antigo injetou cedo nao volta a furar: ele so
## conta como descoberto p/ repeticao.
func _migrar_janela_t24() -> void:
    _temas_descobertos = 0
    var maior := -1
    var ultimo_dia := 0
    var dia_tema6 := 0
    for i in _desenhos.size():
        var indice := int(_desenhos[i])
        _temas_descobertos |= 1 << indice
        maior = maxi(maior, indice)
        var dia_desenho := int(_desenhos_dias[i]) \
            if i < _desenhos_dias.size() else 0
        ultimo_dia = maxi(ultimo_dia, dia_desenho)
        if indice == 6:
            dia_tema6 = maxi(dia_tema6, dia_desenho)
    _cursor_tema = (maior + 1) % DESENHO_MAX
    _ultimo_tema_novo_dia = ultimo_dia
    _semana_tema6 = _semana_do_dia(dia_tema6) \
        if dia_tema6 > 0 else 0
    _semana_contagem = _semana_do_dia(ultimo_dia) \
        if ultimo_dia > 0 else 0
    _temas_novos_semana = 0
    if _semana_contagem > 0:
        for dia_desenho in _desenhos_dias:
            if _semana_do_dia(int(dia_desenho)) \
                    == _semana_contagem \
                    and int(dia_desenho) > 0:
                _temas_novos_semana += 1
        _temas_novos_semana = mini(_temas_novos_semana,
            DESENHO_T24_MAX_NOVOS_SEMANA)
    _repeticao_dia = ultimo_dia
    _repeticoes_dia = DESENHO_T24_MAX_REPETICOES_DIA \
        if ultimo_dia > 0 else 0


# ---------- checks da suite (--teste-interacao) ----------

## Checks novos K13/K26/K23, sem depender do estado em que a
## suite deixou a casa: restaura TV, desenhos, logica e
## posicoes no fim. Retorna {nome: bool}.
func testar() -> Dictionary:
    var checks := {}
    var logica = _logica()
    var desenhos_antes := _desenhos.duplicate()
    var desenhos_dias_antes := _desenhos_dias.duplicate()
    var janela_antes := estado_save()  # T2.4: restaura no fim
    var tema_livro_antes := _tema_livro
    var dancou_antes := _dancou_hoje
    var viu_antes := _viu_desenho_hoje
    var tv_antes: bool = _main._casa.esta_ligado("sala_tv")
    var pos_mae := _jogador.global_position
    var pos_filho := _filho.global_position
    var ativo_antes := false
    var estado_antes := ""
    if logica:
        ativo_antes = logica.ativo
        estado_antes = logica.estado
    # K13: grade por horario + slide unico com 1 material
    checks["k13_grade"] = programa_para_hora(480.0) == "desenho" \
        and programa_para_hora(1140.0) == "jornal" \
        and programa_para_hora(1080.0) == "musical"
    _main._casa.alternar("sala_tv", true)
    _tv_ligada = true
    forcar_programa("desenho")
    var uv_manha := _slide_mat.uv1_offset.y
    forcar_programa("jornal")
    checks["k13_slide"] = _slide != null and _slide.visible \
        and uv_manha == 0.0 \
        and _slide_mat.uv1_offset.y == 0.5 \
        and _slide.material_override == _slide_mat
    forcar_programa("propaganda")
    checks["k13_propaganda"] = programa_atual() == "propaganda" \
        and _slide_mat.uv1_offset.y == 0.75
    forcar_programa("")
    # K23: cap de 8, quads e save
    _desenhos.clear()
    for i in 10:
        adicionar_desenho(i)
    var visiveis := 0
    for quad in _quads_desenho:
        if (quad as MeshInstance3D).visible:
            visiveis += 1
    checks["k23_cap8"] = _desenhos.size() == DESENHO_MAX \
        and visiveis == DESENHO_MAX \
        and int(_desenhos[0]) == 2  # os 2 antigos sairam
    var salvo := estado_save()
    _desenhos.clear()
    _aplicar_desenhos()
    aplicar_estado_save(salvo)
    checks["k23_save"] = _desenhos.size() == DESENHO_MAX
    # K23 ajuste: frequencia x estresse (alto = mais seguido,
    # baixo = demora mais), ancoras e monotonicidade
    var i0 := intervalo_desenho_para_estresse(0.0)
    var i25 := intervalo_desenho_para_estresse(25.0)
    var i50 := intervalo_desenho_para_estresse(
        DESENHO_ESTRESSE_REFERENCIA)
    var i75 := intervalo_desenho_para_estresse(75.0)
    var i100 := intervalo_desenho_para_estresse(100.0)
    checks["k23_estresse_intervalo"] = i0 \
        == DESENHO_INTERVALO_ESTRESSE_MIN \
        and i50 == DESENHO_INTERVALO \
        and i100 == DESENHO_INTERVALO_ESTRESSE_MAX \
        and i0 > i25 and i25 > i50 and i50 > i75 \
        and i75 > i100 \
        and intervalo_desenho_para_estresse(-20.0) == i0 \
        and intervalo_desenho_para_estresse(140.0) == i100
    # contagem do timer: estresse alto anda ~2x, baixo ~0,5x;
    # tedio alto dele continua dobrando por cima (regra antiga)
    checks["k23_estresse_ritmo"] = is_equal_approx(
            ritmo_desenho_para(100.0, 0.0), 2.0) \
        and is_equal_approx(ritmo_desenho_para(0.0, 0.0), 0.5) \
        and is_equal_approx(ritmo_desenho_para(50.0, 0.0), 1.0) \
        and is_equal_approx(ritmo_desenho_para(100.0, 80.0), 4.0) \
        and is_equal_approx(ritmo_desenho_para(0.0, 80.0), 1.0)
    # leitura ao vivo: estresse da logica manda no intervalo
    if logica:
        var estresse_antes := float(
            logica.mae.get("estresse", 50.0))
        var ativo_antes_k23: bool = logica.ativo
        logica.ativo = true
        logica.mae["estresse"] = 100.0
        var alto_ok := intervalo_desenho_atual() \
            == DESENHO_INTERVALO_ESTRESSE_MAX
        logica.mae["estresse"] = 0.0
        var baixo_ok := intervalo_desenho_atual() \
            == DESENHO_INTERVALO_ESTRESSE_MIN
        logica.mae["estresse"] = estresse_antes
        logica.ativo = ativo_antes_k23
        checks["k23_estresse_leitura"] = alto_ok and baixo_ok
    else:
        checks["k23_estresse_leitura"] = false
    # save antigo (sem campo novo nenhum: o ajuste nao tocou
    # estado) carrega e o teto da porta segue respeitado
    aplicar_estado_save({"desenhos": [0, 1, 2, 3, 4, 5, 6, 7, 0]})
    checks["k23_save_antigo_teto"] = \
        _desenhos.size() == DESENHO_MAX
    # K26: danca completa rende forte; repetida no dia, 1/4
    if logica:
        logica.ativo = true
        logica.estado = "dia"
        logica.mae["estresse"] = 60.0
        logica.mae["energia"] = 80.0
        logica.filho_nec["atencao"] = 80.0
        logica.filho_nec["tedio"] = 80.0
        _danca_dia = -1
        _jogador.global_position = Vector3(2.3, 0.05, -2.2)
        _filho.global_position = Vector3(2.3, 0.05, -1.4)
        var comecou := iniciar_danca()
        _avancar_danca(DANCA_SEG * 0.5)
        var meio_ok := _dancando and _programa == "musical"
        _avancar_danca(DANCA_SEG * 0.5)
        checks["k26_danca"] = comecou and meio_ok \
            and not _dancando \
            and float(logica.filho_nec["atencao"]) < 45.0 \
            and float(logica.filho_nec["tedio"]) < 50.0 \
            and float(logica.mae["estresse"]) < 50.0 \
            and float(logica.mae["energia"]) > 74.0
        var estresse_antes := float(logica.mae["estresse"])
        iniciar_danca()
        _avancar_danca(DANCA_SEG)
        checks["k26_antifarm"] = estresse_antes \
            - float(logica.mae["estresse"]) < 5.0
        logica.ativo = ativo_antes
        logica.estado = estado_antes
    else:
        checks["k26_danca"] = false
        checks["k26_antifarm"] = false
    # Desenho por % (2026-12-29): marcos crescentes
    # liberam temas na ordem, ultimo so em 100%;
    # caps sobem com o estresse, teto 3/dia, cap 8.
    aplicar_estado_save({"desenhos": [], "desenhos_dias": []})
    _tema_livro = ""
    _dancou_hoje = false
    _viu_desenho_hoje = false
    var ordem: Array = []
    var marcos_ok := true
    # estresse subindo dia a dia: cada tema so sai no
    # marco dele (tentativa abaixo do marco nao cola)
    var estresse_por_tema := [10.0, 25.0, 40.0, 55.0,
        70.0, 82.0, 92.0, 100.0]
    for tema in DESENHO_MAX:
        var dia_t := tema + 1
        var semana_t := _semana_do_dia(dia_t)
        var abaixo := decidir_tema_desenho(dia_t,
            semana_t, 7200.0,
            marco_estresse_tema(tema) - 1.0) \
            if tema > 0 else {"indice": -1, "novo": false}
        if tema > 0 and bool(abaixo.get("novo", false)):
            marcos_ok = false
        var decisao := decidir_tema_desenho(dia_t,
            semana_t, 7200.0, estresse_por_tema[tema])
        if int(decisao["indice"]) != tema \
                or not bool(decisao["novo"]):
            marcos_ok = false
            break
        ordem.append(tema)
        adicionar_desenho(tema)
        registrar_desenho_colado(tema, true, dia_t,
            semana_t, estresse_por_tema[tema])
    checks["desenho_pct_marcos"] = marcos_ok \
        and ordem == [0, 1, 2, 3, 4, 5, 6, 7] \
        and _desenho_100_dia == 8 \
        and _desenhos.size() <= DESENHO_MAX
    # frequencia: cap de novos/dia sobe com o estresse
    checks["desenho_pct_caps"] = cap_novos_dia(30.0) == 2 \
        and cap_novos_dia(60.0) == 3 \
        and cap_novos_dia(95.0) == 4
    # protecao da 1a hora + livro tardio: so familia, e
    # tempo desconhecido (-1) mantem a protecao ligada
    aplicar_estado_save({"desenhos": [],
        "desenhos_dias": [], "cursor_tema": 1,
        "temas_descobertos": 1})
    definir_tema_livro("foguete")  # apelido do sol (7)
    var na_protecao := decidir_tema_desenho(8, 2, 600.0, 90.0)
    var sem_tempo := decidir_tema_desenho(8, 2, -1.0, 90.0)
    var fora_protecao := decidir_tema_desenho(8, 2, 7200.0, 90.0)
    # S3: marco cruzado (90% >= 25) libera tema novo
    # mesmo na 1a hora/tempo desconhecido; livro tardio
    # continua sem injetar (check seguinte)
    checks["t24_primeira_hora_livro"] = \
        int(na_protecao["indice"]) == 1 \
        and bool(na_protecao["novo"]) \
        and int(sem_tempo["indice"]) == 1 \
        and bool(sem_tempo["novo"]) \
        and int(fora_protecao["indice"]) == 1 \
        and bool(fora_protecao["novo"])
    definir_tema_livro("taxi")  # caixa verde (4) nao descoberta
    aplicar_estado_save({"desenhos": [0, 1],
        "desenhos_dias": [1, 8], "cursor_tema": 2,
        "temas_descobertos": 3, "ultimo_tema_novo_dia": 15,
        "semana_contagem": 3, "temas_novos_semana": 1,
        "novos_dia_contagem": 15, "novos_no_dia": 1,
        "total_dia_contagem": 15, "total_no_dia": 1})
    var livro_tardio := decidir_tema_desenho(15, 3, 7200.0, 30.0)
    checks["t24_livro_nao_injeta"] = \
        int(livro_tardio["indice"]) == 0 \
        and not bool(livro_tardio["novo"]) \
        and _cursor_tema == 2
    # S3: sequencia em ordem conforme o estresse sobe
    # NO MESMO DIA (era o que nao aparecia): estresse
    # 0->30 cola familia+mae_grande (cap 2), 60 libera
    # o terceiro, marco pendente acelera o timer
    aplicar_estado_save({"desenhos": [],
        "desenhos_dias": []})
    _tema_livro = ""
    _dancou_hoje = false
    _viu_desenho_hoje = false
    var seq_s3: Array = []
    for estresse_s3 in [5.0, 30.0, 60.0]:
        var d_s3 := decidir_tema_desenho(3, 1, 600.0,
            estresse_s3)
        if bool(d_s3.get("novo", false)):
            seq_s3.append(int(d_s3["indice"]))
            adicionar_desenho(int(d_s3["indice"]))
            registrar_desenho_colado(
                int(d_s3["indice"]), true, 3, 1,
                estresse_s3)
    checks["s3_sequencia_mesmo_dia"] = seq_s3 == [0, 1, 2] \
        and _desenhos == [0, 1, 2] \
        and marco_pendente(55.0) \
        and not marco_pendente(54.0)
    checks["leve"] = int(medidas()["triangulos"]) <= 20
    # restaura o mundo
    if _dancando:
        parar_danca(false)
    aplicar_estado_save(janela_antes)
    _tema_livro = tema_livro_antes
    _dancou_hoje = dancou_antes
    _viu_desenho_hoje = viu_antes
    _desenhos = desenhos_antes
    _desenhos_dias = desenhos_dias_antes
    _aplicar_desenhos()
    forcar_programa("")
    if _main._casa.esta_ligado("sala_tv") != tv_antes:
        _main._casa.alternar("sala_tv", true)
    _tv_ligada = tv_antes
    if _slide:
        _slide.visible = tv_antes
    _jogador.global_position = pos_mae
    _filho.global_position = pos_filho
    _jogador.parar_animacao()
    _filho.parar_animacao()
    return checks
