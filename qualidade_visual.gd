extends Node
## F4 (Lista 2) — nivel de qualidade adaptativo.
##
## Rede de seguranca pro notebook fraco (2 nucleos, GPU integrada,
## ~1,78 GB RAM): resolucao 3D menor (scaling_3d), sombra do sol
## 1024/512/desligada e cap opcional de 30 FPS. Quatro escolhas no
## menu: Alta / Media / Baixa / Automatico (padrao). No Automatico
## o nivel sobe/desce pelo FPS medio com histerese: so desce com
## FPS baixo sustentado, so sobe com folga sustentada, e ha um
## resfriamento depois de cada troca pra nao oscilar. Na Baixa o
## cap e 30 FPS, entao "folga" ali e bater no cap (>=28,5
## sustentado): com o limiar de 50 o automatico nunca sairia da
## Baixa (correcao do avaliador da Fase F).
##
## A escolha persiste em user://qualidade.cfg e vale pro menu e
## pro jogo (scaling e por viewport raiz; sombra e cap sao globais).
## Aplicar e estatico pra o menu (menu.gd) usar sem instancia; a
## instancia vive no main.gd e so o Automatico roda nela (e so no
## jogo, nao no fundo do menu).
##
## API:
##   QualidadeVisual.escolha() -> "alta"|"media"|"baixa"|"auto"
##   QualidadeVisual.definir_escolha(e, viewport)  # salva + aplica
##   QualidadeVisual.aplicar_nivel(n, viewport)    # 0 alta 1 media 2 baixa
##   QualidadeVisual.criar_botao(viewport) -> Button que gira a escolha
##   instancia.nivel_atual() / instancia.testar() (suite)

const ARQUIVO := "user://qualidade.cfg"
const ESCOLHAS := ["auto", "alta", "media", "baixa"]
const ROTULOS := {
    "auto": "Automático", "alta": "Alta",
    "media": "Média", "baixa": "Baixa",
}
## nivel -> [scaling_3d, sombra_direcional (0=desligada), cap_fps]
const NIVEIS := [
    [1.0, 1024, 0],    # 0 alta: como a build sempre foi
    [0.85, 512, 0],    # 1 media
    [0.75, 0, 30],     # 2 baixa: sem sombra do sol + cap 30
]
const NIVEL_DA_ESCOLHA := {"alta": 0, "media": 1, "baixa": 2}

# Histerese do automatico (segundos de FPS medio por janela).
const JANELA := 2.0          # janela de avaliacao
const AQUECIMENTO := 3.0     # ignora o comeco (carregamento)
const FPS_DESCE := 24.0      # abaixo disso, sustentado, desce
const FPS_SOBE := 50.0       # acima disso, sustentado, sobe
const FPS_SOBE_BAIXA := 28.5 # na Baixa (cap 30): bater no cap
const JANELAS_DESCE := 2     # 2 janelas baixas seguidas = desce
const JANELAS_SOBE := 4      # subir exige mais prova que descer
const RESFRIAMENTO := 8.0    # pausa apos trocar de nivel

var _automatico_ativo := false  # so no jogo (main sem modo_menu)
var _nivel := 0
var _tempo := 0.0
var _janela_t := 0.0
var _janela_frames := 0
var _baixas := 0
var _altas := 0
var _resfriando := 0.0


## Cache da escolha: _process do automatico consulta todo frame e
## reler o arquivo do disco a 60 Hz seria custo bobo no notebook
## fraco (correcao do avaliador). Config corrompida/valor invalido
## na primeira leitura cai pra "auto" e o menu regrava valido.
static var _escolha_cache := ""


static func escolha() -> String:
    if _escolha_cache != "":
        return _escolha_cache
    _escolha_cache = "auto"
    var cfg := ConfigFile.new()
    if cfg.load(ARQUIVO) == OK:
        var e := String(cfg.get_value("qualidade", "escolha", "auto"))
        if e in ESCOLHAS:
            _escolha_cache = e
    return _escolha_cache


static func definir_escolha(e: String, viewport: Viewport) -> void:
    if e not in ESCOLHAS:
        return
    _escolha_cache = e
    var cfg := ConfigFile.new()
    cfg.set_value("qualidade", "escolha", e)
    cfg.save(ARQUIVO)
    # manual aplica ja; auto comeca na media e o jogo ajusta
    aplicar_nivel(1 if e == "auto"
        else int(NIVEL_DA_ESCOLHA.get(e, 0)), viewport)


static func aplicar_nivel(nivel: int, viewport: Viewport) -> void:
    nivel = clampi(nivel, 0, NIVEIS.size() - 1)
    var cfg_nivel: Array = NIVEIS[nivel]
    if viewport:
        viewport.scaling_3d_scale = float(cfg_nivel[0])
        # debug visual 2026-12-27: sem AA nenhum (msaa_3d=0 no
        # projeto) a borda do sofa/ripado/cortina serrava e
        # moireava, pior no scaling 0,85 da Media. FXAA e o
        # AA barato do Compatibility (1 passe de tela cheia,
        # zero draw call); Baixa desliga junto do resto.
        viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA \
            if nivel < 2 else Viewport.SCREEN_SPACE_AA_DISABLED
    var sombra := int(cfg_nivel[1])
    if sombra > 0:
        RenderingServer.directional_shadow_atlas_set_size(
            sombra, true)
    # sombra 0 = desligar no sol; quem tem o sol e o main, que
    # consulta sombra_ligada() — aqui so o atlas e o cap sao globais
    Engine.max_fps = int(cfg_nivel[2])


static func sombra_ligada(nivel: int) -> bool:
    return int(NIVEIS[clampi(nivel, 0, 2)][1]) > 0


static func proxima_escolha(e: String) -> String:
    var i := ESCOLHAS.find(e)
    return ESCOLHAS[(i + 1) % ESCOLHAS.size()]


## Botao que gira a escolha (menu principal e pausa usam o mesmo).
## O dono do botao liga o sinal "pressed" se quiser som/aviso extra;
## a troca em si ja acontece aqui e o rotulo se atualiza.
static func criar_botao(viewport: Viewport) -> Button:
    var b := Button.new()
    b.name = "BotaoQualidade"
    b.text = "Qualidade: " + String(ROTULOS[escolha()])
    b.pressed.connect(func() -> void:
        var nova := proxima_escolha(escolha())
        definir_escolha(nova, viewport)
        b.text = "Qualidade: " + String(ROTULOS[nova]))
    return b


## main.gd chama uma vez: aplica a escolha salva e, no jogo (nao no
## fundo do menu), liga o automatico se for a escolha.
func setup(automatico: bool) -> void:
    _automatico_ativo = automatico
    var e := escolha()
    # auditoria: automatico comeca na Media (1a impressao leve
    # no notebook fraco) e sobe pra Alta com folga sustentada
    _nivel = 1 if e == "auto" else int(NIVEL_DA_ESCOLHA.get(e, 0))
    # religa do zero: a pausa chama setup de novo ao trocar a
    # escolha (manual->auto precisa ligar o _process, auto->manual
    # desligar, e o nivel nao pode ficar dessincronizado)
    _tempo = 0.0
    _janela_t = 0.0
    _janela_frames = 0
    _baixas = 0
    _altas = 0
    _resfriando = 0.0
    aplicar_nivel(_nivel, get_viewport())
    set_process(_automatico_ativo and e == "auto")


func nivel_atual() -> int:
    return _nivel


func _process(delta: float) -> void:
    if escolha() != "auto":
        # jogador trocou pra manual no meio: respeita e para
        set_process(false)
        return
    _tempo += delta
    if _tempo < AQUECIMENTO:
        return
    _resfriando = maxf(0.0, _resfriando - delta)
    _janela_t += delta
    _janela_frames += 1
    if _janela_t < JANELA:
        return
    var fps_medio := float(_janela_frames) / _janela_t
    _janela_t = 0.0
    _janela_frames = 0
    avaliar_janela(fps_medio)


## Uma janela de FPS medio -> talvez troca de nivel. Separado do
## _process pra suite alimentar janelas simuladas sem esperar.
## Retorna o nivel depois da avaliacao.
func avaliar_janela(fps_medio: float) -> int:
    if _resfriando > 0.0:
        _baixas = 0
        _altas = 0
        return _nivel
    var limiar_sobe := FPS_SOBE_BAIXA if _nivel >= 2 else FPS_SOBE
    if fps_medio < FPS_DESCE:
        _baixas += 1
        _altas = 0
    elif fps_medio >= limiar_sobe:
        _altas += 1
        _baixas = 0
    else:
        _baixas = 0
        _altas = 0
    if _baixas >= JANELAS_DESCE and _nivel < 2:
        _trocar(_nivel + 1)
    elif _altas >= JANELAS_SOBE and _nivel > 0:
        _trocar(_nivel - 1)
    return _nivel


func _trocar(novo: int) -> void:
    _nivel = novo
    _baixas = 0
    _altas = 0
    _resfriando = RESFRIAMENTO
    aplicar_nivel(_nivel, get_viewport())
    # o sol mora no main: avisa pra ligar/desligar a sombra dele
    var main = get_parent()
    if main and main.has_method("_ao_mudar_qualidade"):
        main._ao_mudar_qualidade(_nivel)
    print("QUALIDADE_AUTO nivel=", _nivel,
        " scaling=", NIVEIS[_nivel][0],
        " sombra=", NIVEIS[_nivel][1], " cap=", NIVEIS[_nivel][2])


## Suite: histerese desce/sobe sem oscilar e aplicar mexe de verdade
## no viewport/cap (restaurando a escolha do jogador no fim).
func testar() -> Dictionary:
    var vp := get_viewport()
    var escolha_antes := escolha()
    var nivel_antes := _nivel
    var resfriando_antes := _resfriando
    # desce: 1 janela baixa nao basta, 2 descem; resfriamento trava
    _nivel = 0
    _resfriando = 0.0
    _baixas = 0
    _altas = 0
    var desceu_cedo := avaliar_janela(15.0) != 0
    var desceu := avaliar_janela(15.0) == 1
    var travou := avaliar_janela(10.0) == 1 \
        and avaliar_janela(10.0) == 1
    # sobe: exige 4 janelas com folga, sem resfriamento
    _resfriando = 0.0
    var subiu_cedo := false
    for i in 3:
        subiu_cedo = subiu_cedo or avaliar_janela(60.0) != 1
    var subiu := avaliar_janela(60.0) == 0
    # zona morta nao mexe
    _resfriando = 0.0
    var zona_morta := avaliar_janela(35.0) == 0 \
        and avaliar_janela(35.0) == 0
    # Baixa tem cap 30: 27 FPS sustentado nao sobe, bater no cap
    # (29) por 4 janelas sobe pra Media (sem isso ficava presa)
    _nivel = 2
    _resfriando = 0.0
    _baixas = 0
    _altas = 0
    var baixa_preso := true
    for i in 4:
        baixa_preso = baixa_preso and avaliar_janela(27.0) == 2
    var baixa_subiu_cedo := false
    for i in 3:
        baixa_subiu_cedo = baixa_subiu_cedo \
            or avaliar_janela(29.0) != 2
    var baixa_subiu := avaliar_janela(29.0) == 1
    # aplicar baixa: scaling 0,75 + cap 30; alta restaura
    aplicar_nivel(2, vp)
    var baixa_ok: bool = absf(vp.scaling_3d_scale - 0.75) < 0.001 \
        and Engine.max_fps == 30 and not sombra_ligada(2)
    aplicar_nivel(1, vp)
    var media_ok: bool = absf(vp.scaling_3d_scale - 0.85) < 0.001 \
        and Engine.max_fps == 0 and sombra_ligada(1)
    # restaura escolha/nivel do jogador
    _nivel = nivel_antes
    _resfriando = resfriando_antes
    _baixas = 0
    _altas = 0
    definir_escolha(escolha_antes, vp)
    if escolha_antes == "auto":
        aplicar_nivel(_nivel, vp)
    return {
        "histerese": not desceu_cedo and desceu and travou
            and not subiu_cedo and subiu and zona_morta
            and baixa_preso and not baixa_subiu_cedo and baixa_subiu,
        "niveis": baixa_ok and media_ok,
        "escolha": escolha(),
    }
