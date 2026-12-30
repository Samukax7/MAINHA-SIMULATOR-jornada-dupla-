extends Node
## F5 (Lista 2) — direcao de luz, cor e hora do dia.
##
## Paleta fechada da casa (60-30-10: pastel quente domina, madeira/
## marrom apoia, acento do Lukas pontua) e a hora dirigindo sol,
## ambiente, ceu e fog por keyframes interpolados: manha fria,
## meio-dia neutro, fim de tarde dourado, noite so lampada (sol
## vira lua fraca azulada). Luz quente dos comodos contra janela
## fria: a primeira omni de cada comodo (teto) fica quente, as
## demais (perto da janela) frias — mesmas luzes de sempre, so a
## cor muda: zero draw call novo, zero textura.
##
## API propria e limpa:
##   aplicar_hora(h)          # h em horas, 0..24 (ex.: 17.5)
##   aplicar_hora_minutos(m)  # m em minutos do dia (ex.: 1050)
##   hora_atual() -> float
##   PALETA                   # cores fechadas da casa
##
## Gancho com o relogio da logica (D1): se main._logica existir e
## estiver ativo, este modulo le logica.hora_min e aplica TODO
## frame. A logica tambem escreve no sol todo frame
## (logica_dia._atualizar_sol via _avancar); como este no entra
## DEPOIS dela na arvore, reaplicar todo frame e o que faz a
## direcao daqui vencer de verdade — aplicar so 4x/s deixava o
## sol da logica valendo nos outros frames, com um flash da
## direcao a cada ~1 s (correcao do avaliador da Fase F, com
## check de regressao no testar()). A interpolacao e cacheada
## por hora quantizada; reaplicar so reescreve as propriedades.
## Na integracao, o limpo e a logica parar de escrever no sol e
## so expor hora_min — ate la, nada da logica foi editado por
## esta fase. Sem logica ativa (menu, screenshot, suite), vale
## HORA_PADRAO.
##
## Tonemap: AgX testado contra o Filmic anterior em screenshot
## (fotos-fase-f/); o escolhido fica em TONEMAP abaixo.

const HORA_PADRAO := 10.0
const TONEMAP := Environment.TONE_MAPPER_AGX

## K42 fatia L1 (2026-12-28) — dial de luz, custo zero:
## o "seco" era razao, nao cor (analise em
## mainha-luz-texturas-analise/RELATORIO.md). Sol:ambiente
## 2,4:1 lavava o pastel, sol a 70 graus so pegava topo/
## piso, omni de dia somava por cima. Dials sao
## MULTIPLICADORES sobre os keyframes QUADROS (cores e
## forma da curva intactas), nomeados e reversiveis:
## --k42-luz=antes volta TODOS os valores pre-K42 no mesmo
## build (A/B mesma camera/hora); rollback definitivo e
## apagar este bloco e os usos. Zero textura/draw/luz nova.
const K42_SOL_DIA := 1.05        # 10h: 0,92 -> 0,97
const K42_AMBIENTE_DIA := 0.84   # 10h: 0,38 -> 0,32
const K42_AMBIENTE_NOITE := 0.75 # 21h30: 0,16 -> 0,12
const K42_OMNI_DIA := 0.32       # lampada de dia (era 0,42)
const K42_JANELA_FILL := 0.50    # base da janela (era 0,38)
const K42_ATENUACAO_TETO := 0.90 # poca noturna (era 0,75)
const K42_SOL_PITCH_MAX := 58.0  # culminacao (era 70)
## valores pre-K42, so pro --k42-luz=antes
const K42_ANTES := {
    "sol_dia": 1.0, "ambiente_dia": 1.0,
    "ambiente_noite": 1.0, "omni_dia": 0.42,
    "janela_fill": 0.38, "atenuacao_teto": 0.75,
    "pitch_max": 70.0,
}

## Paleta fechada (60-30-10). Interior pastel quente; acentos do
## Lukas (roxo neon/preto/rosa/ciano) so em menu/HUD/prompts.
const PALETA := {
    "parede_pastel": Color(0.93, 0.88, 0.80),
    "madeira": Color(0.55, 0.38, 0.26),
    "marrom_escuro": Color(0.36, 0.18, 0.14),
    "luz_quente": Color(1.0, 0.84, 0.62),
    # debug 2026-12-27: o azul saturado pintava um circulo
    # frio na parede do quarto (omni colada na janela)
    "janela_fria": Color(0.85, 0.91, 1.0),
    "neutra": Color(1.0, 0.93, 0.84),
    "roxo_neon": Color(0.62, 0.35, 0.95),
    "rosa": Color(0.98, 0.72, 0.78),
    "ciano": Color(0.35, 0.90, 1.0),
    "preto": Color(0.08, 0.06, 0.10),
    "verde_menta": Color(0.72, 0.90, 0.82),
}

## Keyframes da hora: [hora, sol_cor, sol_energia, ambiente_cor,
## ambiente_energia, ceu_topo, ceu_horizonte, fog_cor, exposicao]
## Debug visual 2026-12-27 (iluminacao estranha): sol de dia
## -12% e ambiente +12% — a mancha de sol na parede/piso
## estourava pra branco chapado (escritorio/sala) enquanto o
## lado sem sol caia pra quase preto (sofa azul-marinho).
const QUADROS := [
    [5.5, Color(0.65, 0.72, 0.95), 0.10, Color(0.55, 0.62, 0.82),
        0.16, Color(0.16, 0.24, 0.48), Color(0.62, 0.66, 0.82),
        Color(0.55, 0.60, 0.78), 0.82],
    [7.0, Color(0.82, 0.88, 1.0), 0.50, Color(0.72, 0.80, 0.95),
        0.30, Color(0.30, 0.50, 0.85), Color(0.80, 0.87, 0.96),
        Color(0.74, 0.82, 0.94), 0.88],
    [10.0, Color(1.0, 0.95, 0.87), 0.92, Color(0.85, 0.88, 0.95),
        0.38, Color(0.20, 0.42, 0.80), Color(0.78, 0.86, 0.95),
        Color(0.76, 0.84, 0.94), 0.92],
    [12.5, Color(1.0, 0.97, 0.92), 1.00, Color(0.88, 0.90, 0.96),
        0.42, Color(0.18, 0.40, 0.82), Color(0.80, 0.88, 0.96),
        Color(0.78, 0.86, 0.95), 0.94],
    [15.5, Color(1.0, 0.93, 0.80), 0.92, Color(0.87, 0.87, 0.94),
        0.38, Color(0.22, 0.44, 0.82), Color(0.82, 0.87, 0.94),
        Color(0.79, 0.84, 0.93), 0.92],
    [17.5, Color(1.0, 0.78, 0.52), 0.78, Color(0.90, 0.80, 0.72),
        0.33, Color(0.30, 0.42, 0.78), Color(0.98, 0.80, 0.60),
        Color(0.92, 0.78, 0.66), 0.90],
    [18.8, Color(1.0, 0.62, 0.42), 0.38, Color(0.78, 0.66, 0.68),
        0.22, Color(0.24, 0.30, 0.62), Color(0.97, 0.62, 0.48),
        Color(0.85, 0.64, 0.58), 0.86],
    [19.6, Color(0.55, 0.65, 0.95), 0.10, Color(0.42, 0.48, 0.70),
        0.13, Color(0.08, 0.12, 0.32), Color(0.34, 0.38, 0.58),
        Color(0.30, 0.34, 0.52), 0.82],
    [21.5, Color(0.50, 0.62, 0.95), 0.12, Color(0.36, 0.42, 0.64),
        0.16, Color(0.05, 0.08, 0.24), Color(0.22, 0.27, 0.44),
        Color(0.20, 0.24, 0.40), 0.80],
    [24.0, Color(0.50, 0.62, 0.95), 0.12, Color(0.36, 0.42, 0.64),
        0.16, Color(0.05, 0.08, 0.24), Color(0.22, 0.27, 0.44),
        Color(0.20, 0.24, 0.40), 0.80],
]

var _main = null
var _sol: DirectionalLight3D
var _ambiente: Environment
var _ceu: ProceduralSkyMaterial
var _hora := HORA_PADRAO
var _ultima_hora_aplicada := -1.0
var _ouvintes_hora: Array = []  # Fase I: pacote de hora unico
var _omnis_base: Array = []  # [OmniLight3D, energia_base]
var _cache_hora := -1.0
var _cache_quadro: Array = []
var _k42_antes := false  # --k42-luz=antes: A/B sem rebuild


## Dial K42 ativo ou o valor pre-K42 (ver constantes).
func _k42(nome: String, valor: float) -> float:
    return float(K42_ANTES[nome]) if _k42_antes else valor


## main.gd chama depois de criar luzes/logica (a ordem na arvore
## importa: este no processa depois da logica, ver cabecalho).
func setup(main) -> void:
    _main = main
    _k42_antes = OS.get_cmdline_user_args() \
        .has("--k42-luz=antes")
    _sol = main.get_node_or_null("Sol") as DirectionalLight3D
    var we := main.get_node_or_null("WorldEnvironment") \
        as WorldEnvironment
    if we and we.environment:
        # duplica: o Environment da cena e compartilhado com o
        # fundo do menu; cada instancia dirige a sua copia
        _ambiente = we.environment.duplicate() as Environment
        we.environment = _ambiente
        if _ambiente.sky and _ambiente.sky.sky_material \
                is ProceduralSkyMaterial:
            var sky := _ambiente.sky.duplicate() as Sky
            _ceu = sky.sky_material.duplicate() \
                as ProceduralSkyMaterial
            sky.sky_material = _ceu
            _ambiente.sky = sky
        # K42 sonda: fonte do ambiente e o CEU (main.tscn=3),
        # nao cor chapada — ambient_light_color/energy dos
        # keyframes MODULAM a contribuicao do ceu (hemisferio
        # topo/horizonte continua), e o reflexo segue ceu p/
        # metal/vidro. Explicito aqui pra cena nao mudar a
        # curva em silencio; A/B --k42-luz=antes prova que
        # a energia morde (diff medido no relatorio K42).
        _ambiente.ambient_light_source = \
            Environment.AMBIENT_SOURCE_SKY
        _ambiente.reflected_light_source = \
            Environment.REFLECTION_SOURCE_SKY
        _ambiente.tonemap_mode = TONEMAP
        # prova A/B: --tonemap=filmic|agx forca o outro lado
        for arg in OS.get_cmdline_user_args():
            if arg == "--tonemap=filmic":
                _ambiente.tonemap_mode = \
                    Environment.TONE_MAPPER_FILMIC
            elif arg == "--tonemap=agx":
                _ambiente.tonemap_mode = \
                    Environment.TONE_MAPPER_AGX
        _ambiente.adjustment_enabled = true
        _ambiente.adjustment_brightness = 1.0
        _ambiente.adjustment_contrast = 1.03
        _ambiente.adjustment_saturation = 1.06
        # fog so pro exterior: comeca depois da diagonal do
        # apartamento (~11,7 m) pra nao lavar o interior
        _ambiente.fog_enabled = true
        _ambiente.fog_mode = Environment.FOG_MODE_DEPTH
        # Fase I: comeca depois da diagonal do apartamento
        # (~11,7 m) e termina alem da camada longe do diorama
        # (50-90 m), que dissolve no fog sem lavar o interior
        _ambiente.fog_depth_begin = 16.0
        _ambiente.fog_depth_end = 95.0
        _ambiente.fog_sky_affect = 0.45
    _pintar_luzes_dos_comodos()
    aplicar_hora(HORA_PADRAO)


## Quente no teto x fria na janela (main._luzes: comodo ->
## [omnis]); liga/desliga do jogador intacto. Debug
## 2026-12-27: a omni de janela e FILL, nao lampada — colada
## na parede (0,45 m) com energia de teto ela desenhava um
## circulo azul na parede do quarto/sala; base dela cai pra
## 38%. Atenuacao menor achata o hotspot do teto (omni a
## 0,25 m do forro estourava uma elipse branca em toda hora).
## Banheiro/corredor (1 omni so) ficam neutros, nao ambar.
## A energia final escala com a hora em aplicar_hora: de dia
## o sol+ambiente carregam e a lampada recua pra 42% (antes
## meio-dia somava sol 1,15 + 2 omnis cheias + ambiente e
## lavava a cor de tudo — almofada mostarda virava bege).
func _pintar_luzes_dos_comodos() -> void:
    if _main == null or not ("_luzes" in _main):
        return
    _omnis_base.clear()
    for comodo in _main._luzes:
        var luzes: Array = _main._luzes[comodo]
        for i in luzes.size():
            var luz := luzes[i] as OmniLight3D
            if luz == null:
                continue
            if i == 0:
                luz.light_color = PALETA["neutra"] \
                    if comodo in ["banheiro", "corredor"] \
                    else PALETA["luz_quente"]
                # K42: atenuacao maior = poca com queda a
                # noite em vez de banho uniforme (hotspot do
                # teto vigiado no A/B; --k42-luz=antes volta)
                luz.omni_attenuation = _k42(
                    "atenuacao_teto", K42_ATENUACAO_TETO)
                _omnis_base.append([luz, luz.light_energy])
            else:
                luz.light_color = PALETA["janela_fria"]
                luz.omni_attenuation = 0.90
                # K42: janela vira fill direcional de verdade
                # (base 0,38 -> 0,50) enquanto o teto recua
                # de dia — absoluto de dia quase igual
                # (0,50x0,32=0,16 vs 0,38x0,42=0,16), mas quem
                # modela a frente do objeto passa a ser ela
                _omnis_base.append([luz, luz.light_energy
                    * _k42("janela_fill", K42_JANELA_FILL)])


func hora_atual() -> float:
    return _hora


## Fase I (I1): quem tem visual de hora (janelas acesas,
## postes, nuvens do exterior_vivo) entra no MESMO pacote:
## aplicar_hora chama os ouvintes com (hora, quadro
## interpolado) a cada aplicacao, sem poll proprio.
func registrar_ouvinte_hora(ouvinte: Callable) -> void:
    if ouvinte not in _ouvintes_hora:
        _ouvintes_hora.append(ouvinte)


func aplicar_hora_minutos(minutos: float) -> void:
    aplicar_hora(minutos / 60.0)


func aplicar_hora(h: float) -> void:
    _hora = clampf(h, 0.0, 24.0)
    # cache por hora quantizada (~7 s de jogo): reaplicar todo
    # frame contra o _atualizar_sol da logica nao interpola de novo
    var q: Array
    if not _cache_quadro.is_empty() \
            and absf(_hora - _cache_hora) < 0.002:
        q = _cache_quadro
    else:
        q = _interpolar(_hora)
        _cache_hora = _hora
        _cache_quadro = q
    # K42 L1: "dia" 0..1 pela energia do keyframe; os dials
    # entram proporcionais a ele (noite/lua quase intactos,
    # so o ambiente noturno fecha um pouco p/ poca da lampada)
    var dia := clampf(float(q[2]) / 0.92, 0.0, 1.0)
    if _sol:
        _sol.light_color = q[1]
        _sol.light_energy = float(q[2]) * lerpf(1.0,
            _k42("sol_dia", K42_SOL_DIA), dia)
        # arco do sol: nasce ~6h, culmina 12h30, some ~19h;
        # a noite fica a lua fraca parada no leste. K42:
        # culminacao 70 -> 58 graus: luz rasante pega parede/
        # frente de movel mais horas (antes so topo/piso)
        var t := clampf((_hora - 6.0) / 13.0, 0.0, 1.0)
        var altura := sin(t * PI)
        var pitch_max := _k42("pitch_max", K42_SOL_PITCH_MAX)
        _sol.rotation_degrees = Vector3(
            -16.0 - altura * (pitch_max - 16.0),
            -38.0 + t * 116.0, 0.0)
    if _ambiente:
        _ambiente.ambient_light_color = q[3]
        _ambiente.ambient_light_energy = float(q[4]) * lerpf(
            _k42("ambiente_noite", K42_AMBIENTE_NOITE),
            _k42("ambiente_dia", K42_AMBIENTE_DIA), dia)
        _ambiente.fog_light_color = q[7]
        _ambiente.tonemap_exposure = float(q[8])
    if _ceu:
        _ceu.sky_top_color = q[5]
        _ceu.sky_horizon_color = q[6]
        _ceu.ground_horizon_color = q[6]
    # lampada recua de dia, assume a noite (ver _pintar_...);
    # K42: recua mais (0,42 -> 0,32), sol+ambiente carregam
    var fator_omni := lerpf(1.0,
        _k42("omni_dia", K42_OMNI_DIA), dia)
    for item in _omnis_base:
        (item[0] as OmniLight3D).light_energy = \
            float(item[1]) * fator_omni
    _ultima_hora_aplicada = _hora
    # ouvinte de no ja liberado (backdrop recriado na
    # suite) vira callable morto: poda em vez de
    # SCRIPT ERROR todo frame
    for ouvinte in _ouvintes_hora.duplicate():
        if (ouvinte as Callable).is_valid():
            (ouvinte as Callable).call(_hora, q)
        else:
            _ouvintes_hora.erase(ouvinte)


func _interpolar(h: float) -> Array:
    if h <= float(QUADROS[0][0]):
        return QUADROS[0]
    for i in range(1, QUADROS.size()):
        var b: Array = QUADROS[i]
        if h <= float(b[0]):
            var a: Array = QUADROS[i - 1]
            var t := (h - float(a[0])) \
                / maxf(0.001, float(b[0]) - float(a[0]))
            var r: Array = [h]
            for c in range(1, a.size()):
                if a[c] is Color:
                    r.append((a[c] as Color).lerp(b[c], t))
                else:
                    r.append(lerpf(float(a[c]), float(b[c]), t))
            return r
    return QUADROS[QUADROS.size() - 1]


func _process(_delta: float) -> void:
    var logica = _main._logica if _main and "_logica" in _main \
        else null
    if logica and logica.ativo:
        # todo frame, depois da logica na arvore: vence o
        # _atualizar_sol dela sem editar a logica (ver cabecalho)
        aplicar_hora(float(logica.hora_min) / 60.0)


## Suite: keyframes interpolam, noite e fraca/fria, meio-dia e o
## pico, e aplicar_hora mexe de verdade no sol/ambiente.
func testar() -> Dictionary:
    var hora_antes := _hora
    aplicar_hora(12.5)
    var meio_dia := _sol.light_energy if _sol else 0.0
    var amb_dia := _ambiente.ambient_light_energy \
        if _ambiente else 0.0
    aplicar_hora(21.5)
    var noite := _sol.light_energy if _sol else 9.0
    var sol_frio_noite: bool = _sol != null \
        and _sol.light_color.b > _sol.light_color.r
    aplicar_hora(17.5)
    var dourado: bool = _sol != null \
        and _sol.light_color.r > _sol.light_color.b + 0.3
    aplicar_hora(8.5)  # entre quadros: energia entre os vizinhos
    var interpolou: bool = _sol != null \
        and _sol.light_energy > 0.50 and _sol.light_energy < 0.92
    # lampada recua de dia e volta a noite (debug 2026-12-27)
    var omni_dia := -1.0
    var omni_noite := -1.0
    if not _omnis_base.is_empty():
        aplicar_hora(12.5)
        omni_dia = (_omnis_base[0][0] as OmniLight3D).light_energy
        aplicar_hora(21.5)
        omni_noite = \
            (_omnis_base[0][0] as OmniLight3D).light_energy
    # regressao do gancho: com o dia ativo, um frame de _process
    # reaplica por cima do que a logica escreveu no sol
    var reaplica := false
    var logica = _main._logica if _main and "_logica" in _main \
        else null
    if logica and _sol:
        var ativo_antes: bool = logica.ativo
        var hora_min_antes: float = logica.hora_min
        logica.ativo = true
        logica.hora_min = 21.5 * 60.0
        _sol.light_energy = 9.0  # como se a logica tivesse escrito
        _process(0.016)
        reaplica = _sol.light_energy < 0.15 \
            and _sol.light_color.b > _sol.light_color.r
        logica.ativo = ativo_antes
        logica.hora_min = hora_min_antes
    # K42: razao sol:ambiente de manha e teto de pitch —
    # no --k42-luz=antes os dois voltam ao pre-K42 de proposito
    aplicar_hora(10.0)
    var razao_k42 := 0.0
    if _sol and _ambiente \
            and _ambiente.ambient_light_energy > 0.0:
        razao_k42 = _sol.light_energy \
            / _ambiente.ambient_light_energy
    aplicar_hora(12.5)
    var pitch_k42: float = _sol.rotation_degrees.x \
        if _sol else 0.0
    aplicar_hora(hora_antes)
    return {
        "meio_dia_pico": meio_dia > 0.9 and amb_dia > 0.3
            and omni_dia > 0.0 and omni_noite > omni_dia * 1.8,
        "noite_lua_fraca": noite < 0.15 and sol_frio_noite,
        "tarde_dourada": dourado,
        "interpola": interpolou,
        "reaplica_logica": reaplica,
        "fog_exterior": _ambiente != null and _ambiente.fog_enabled
            and _ambiente.fog_depth_begin >= 14.0,
        "paleta": PALETA.size() >= 8,
        "k42_razao_pitch": _k42_antes or (razao_k42 > 2.8
            and pitch_k42 >= -58.5),
        "k42_razao_10h": razao_k42,
    }
