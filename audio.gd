extends Node
## Audio do MAINHA SIMULATOR (sons do Lukas, 2026-12-26).
## Autoload "Audio": barramentos Musica / Efeitos / Ambiente
## (criados aqui se nao existirem, p/ nao depender de arquivo de
## layout), musica com crossfade menu<->jogo, efeitos one-shot
## com pool de players, passos por distancia percorrida e API de
## eventos p/ a logica depois (campainha, telefone, coracao).
##
## Uso:
##   Audio.tocar_musica_menu() / tocar_musica_jogo()
##   Audio.efeito("select")  # select, confirme, selecionar_moveis
##   Audio.campainha() / Audio.telefone() / Audio.coracao(nivel)
##   T2.6 A/B inerte: Audio.sinal_casa_teste(variante, 1.0)
##   (campanha: sinal_casa(), gate desligado por padrao)
##   Audio.cozinhando(true/false)
##   Sons novos do Lukas (2026-12-28): taxi_carro/taxi_buzina,
##   pc_ligar/pc_desligar, microondas_funcionando (loop) +
##   microondas_bip, gato_miado (cooldown longo),
##   mercado_burburinho (loop) + mercado_passando_compra +
##   caixa_registradora, torneira via agua() (loop, pia),
##   chuveiro via chuveiro() (loop derivado da chuva dele,
##   filtrado/suavizado), descarga e chuva (loop) via
##   chuva(ligar, intensidade). Ambientes
##   em loop entram/saem com fade pelo sistema ambiente();
##   arquivo ausente = nao toca (load sob demanda, sem erro),
##   entao o codigo nao depende da ordem de chegada dos sons.
## Abertura leve (2026-12-27): NENHUM stream carrega no
## _ready -- efeito/musica/ambiente carregam sob demanda na
## primeira vez que tocam (antes eram 8 WAVs + ruido gerado
## antes do menu aparecer). Ciclo de vida da musica: cada
## troca mata o tween anterior e tem geracao propria; pedir
## a musica que ja e a "atual" mas nao esta tocando (ex.:
## crossfade interrompido numa ida e volta rapida
## menu<->jogo) REINICIA em vez de ignorar -- era o bug da
## musica que sumia ao sair e voltar do menu.
##
## Som do estresse (S1/S2/S5/S6/S7, Lukas 2026-12-30):
## este autoload le o estresse da logica (poll 10 Hz, so
## leitura; sem logica ativa = neutro/menu) e dirige:
## S1 musica do jogo desacelera (pitch 1,0 -> 0,85) de
## 60% a 80%; S6 de 80% a 100% crossfade p/ a faixa do
## dia AO CONTRARIO (musica_dia_a_dia_reversa.ogg, reversa
## pre-renderizada da faixa dele, 2,23 MB) e pitch cai
## 0,85 -> 0,62; S5 zumbido agudo em loop nasce em 1%
## quase imperceptivel (-52 dB) e sobe ate o TETO SEGURO
## de -18 dB de player em 100% (arquivo pico -9 dBFS:
## pico final <= -27 dBFS, insuportavel pelo timbre/AM,
## nunca pelo volume); S2 coracao so dispara de 80%
## (gate em coracao()); S7 violino_terror() sting
## sintetizado (cluster dissonante, sem arquivo externo)
## p/ anomalias/desconfortos, cooldown 4 s. Sons gerados
## por codigo (numpy/scipy+ffmpeg): violino_terror.wav
## 310 KB, chiado_tv.ogg 37 KB (S4, Final 1),
## zumbido_estresse.ogg 13 KB, reversa 2,23 MB.
##
## Volumes medidos: musicas ~-14 LUFS (baixadas p/ fundo),
## efeitos curtos com pico entre -1,4 e -5,9 dB (volumes abaixo
## equilibram sem estourar; master com limitador leve nao existe
## no Compatibility, entao o teto e o volume de cada player).

const SONS := {
    "select": "res://assets/sons/select.wav",
    "confirme": "res://assets/sons/confirme.wav",
    "selecionar_moveis": "res://assets/sons/selecionar_moveis.wav",
    "campainha": "res://assets/sons/campainha.wav",
    "telefone": "res://assets/sons/telefone.wav",
    "coracao": "res://assets/sons/coracao.wav",
    "passo": "res://assets/sons/passo.wav",
    "cozinhando": "res://assets/sons/cozinhando.wav",
    # sons do Lukas (2026-12-28)
    "taxi_carro": "res://assets/sons/taxi_carro.ogg",
    "taxi_buzina": "res://assets/sons/taxi_buzina.wav",
    "pc_ligar": "res://assets/sons/pc_ligar.wav",
    "pc_desligar": "res://assets/sons/pc_desligar.wav",
    "microondas_bip": "res://assets/sons/microondas_bip.wav",
    "microondas_funcionando":
        "res://assets/sons/microondas_funcionando.ogg",
    "gato_miado": "res://assets/sons/gato_miado.wav",
    "mercado_passando_compra":
        "res://assets/sons/mercado_passando_compra.ogg",
    "mercado_burburinho":
        "res://assets/sons/mercado_burburinho.ogg",
    "caixa_registradora":
        "res://assets/sons/caixa_registradora.wav",
    "torneira": "res://assets/sons/torneira.ogg",
    # derivado da chuva do Lukas (lowpass, nivel abaixo)
    "chuveiro": "res://assets/sons/chuveiro.ogg",
    "descarga": "res://assets/sons/descarga.wav",
    "chuva": "res://assets/sons/chuva.ogg",
    # gerados por codigo (2026-12-30, S4/S5/S7)
    "violino_terror": "res://assets/sons/violino_terror.wav",
    "chiado_tv": "res://assets/sons/chiado_tv.ogg",
    "zumbido_estresse":
        "res://assets/sons/zumbido_estresse.ogg",
}
const MUSICAS := {
    "menu": "res://assets/sons/musica_menu.ogg",
    "jogo": "res://assets/sons/musica_dia_a_dia.ogg",
    # S6: reversa pre-renderizada da faixa do dia
    "jogo_reversa":
        "res://assets/sons/musica_dia_a_dia_reversa.ogg",
}
## Volume (dB) de cada efeito no player.
const VOLUMES := {
    "select": -10.0, "confirme": -8.0, "selecionar_moveis": -8.0,
    "campainha": -6.0, "telefone": -7.0, "coracao": -6.0,
    "passo": -16.0, "cozinhando": -12.0,
    # sons do Lukas: one-shots na faixa dos efeitos atuais;
    # ambientes (burburinho/chuva/micro/torneira) bem abaixo
    # da musica de fundo (-13 dB) p/ nao competir com ela
    "taxi_carro": -11.0, "taxi_buzina": -9.0,
    "pc_ligar": -10.0, "pc_desligar": -10.0,
    "microondas_bip": -8.0, "microondas_funcionando": -16.0,
    "gato_miado": -9.0, "mercado_passando_compra": -11.0,
    "mercado_burburinho": -19.0, "caixa_registradora": -8.0,
    "torneira": -15.0, "descarga": -9.0, "chuva": -17.0,
    # arquivo ja nasce ~4 dB abaixo da chuva (-29,7 LUFS);
    # player a -12 deixa o chuveiro suave, abaixo da pia
    "chuveiro": -12.0,
    # gerados: sting presente sem jump-scare de volume;
    # chiado/zumbido tem volume dirigido (consts abaixo),
    # estes sao so o ponto de partida do player
    "violino_terror": -12.0, "chiado_tv": -18.0,
    "zumbido_estresse": -52.0,
}
const VOLUME_MUSICA := -13.0  # fundo, sem competir com efeito
## Lukas (2026-12-27/28): os sons gerados pela equipe foram
## removidos e ele adicionou os dele (torneira.ogg p/ pia,
## descarga.wav p/ vaso, chuva.ogg etc.); o chuveiro
## reaproveita a chuva dele filtrada (chuveiro.ogg).
## Vaso/chuveiro COM som agora -- mas e o som DELE, nao o
## ruido gerado removido. Interacoes nao dependem do som:
## arquivo ausente simplesmente nao toca.
const SOM_VASO_E_CHUVEIRO := true
## Cooldowns (s) dos one-shots que nao podem virar spam.
const COOLDOWN_GATO_MIADO := 45.0
const COOLDOWN_TAXI_BUZINA := 6.0
## Lista 4 T2.6 (possibilidade em discussao, NAO canon):
## sinais sonoros curtos da casa p/ A/B -- silencio (ducking
## temporario de Musica+Ambiente), campainha/telefone
## distantes ou atrasados e agua fora de lugar. So streams
## que o Lukas ja colocou (SONS acima, nenhum arquivo novo
## nem gerado) ou silencio. Gate de campanha DESLIGADO por
## padrao: sinal_casa() nao faz nada ate o supervisor ligar
## definir_sinal_casa_aprovado(true) apos aprovacao dele;
## sinal_casa_teste() e o caminho explicito de A/B/dev.
## Um por vez + cooldown longo; intensidade 1 / 0.5 / 0
## (0 = nada, acessibilidade); cancelar_sinal_casa() (e
## ao_voltar_menu) mata tween/player e devolve o duck a 0.
## Sem HUD, sem punicao, sem causa embutida: quem dispara,
## quando e com que protecao (1a hora/semana inicial) e
## decisao da integracao futura, nao daqui.
const VARIANTES_SINAL_CASA := ["silencio_casa",
    "campainha_distante", "campainha_atrasada",
    "telefone_distante", "telefone_atrasado",
    "agua_fora_de_lugar"]
const COOLDOWN_SINAL_CASA := 90.0
## Opcoes do menu (2026-12-28, pedido do Lukas): volume
## separado musica x efeitos + musica liga/desliga, como
## GANHO DE BUS (AudioServer) -- os volume_db medidos dos
## players e o crossfade nao mudam; o slider so escala o
## barramento inteiro. Ambiente (chuva, burburinho, agua,
## cozinhando) acompanha o slider de EFEITOS: e som do
## mundo, nao trilha -- desligar a musica nao cala a casa,
## e baixar efeitos baixa o ambiente junto (decisao
## registrada; slider proprio de ambiente so se pedir).
## Persiste em user://audio.cfg, aplicado ja no _ready
## (antes de qualquer som), slider 0 = mute do bus.
const ARQUIVO_PREFS := "user://audio.cfg"

## Teste aponta p/ arquivo temporario sem sujar a
## preferencia real do jogador.
var arquivo_prefs := ARQUIVO_PREFS
var _vol_musica := 1.0    # 0..1 (slider 0-100%)
var _vol_efeitos := 1.0   # 0..1 (efeitos + ambiente)
var _musica_ligada := true

var _musica_atual := ""
var _players_musica: Array[AudioStreamPlayer] = []
var _indice_musica := 0
var _tween_musica: Tween
var _geracao_musica := 0  # invalida stop atrasado de troca velha
var _streams_musica := {}
var _tween_cozinhando: Tween
var _pool: Array[AudioStreamPlayer] = []
var _streams := {}
var _cozinhando: AudioStreamPlayer
var _descarga_vezes := 0
var _coracao_timer: Timer
var _coracao_nivel := 0.0
var _passo_dist := {}  # id -> distancia acumulada
var _ambientes := {}  # nome -> {player, tween, ligado, geracao}
var _cooldown_ate := {}  # nome -> ticks_msec em que libera
# T2.6: gate/intensidade so em memoria (nao persiste no
# audio.cfg: aprovar e decisao de codigo/integracao, e um
# cfg velho nunca religa sinal sozinho)
var _sinal_casa_aprovado := false
var _sinal_intensidade := 0.5
var _sinal_ativo := false
var _sinal_variante := ""
var _sinal_geracao := 0  # invalida callback de sinal velho
var _sinal_cooldown_ate := 0
var _sinal_duck_db := 0.0  # <=0, so Musica+Ambiente
var _tween_sinal: Tween
var _player_sinal: AudioStreamPlayer
# Desconfortos 2/3 do catalogo T1.1 (encenacao preparada
# p/ A/B, aprovado=false no motor: nada dispara sozinho
# em campanha). Player dedicado + geracao, igual ao
# sinal T2.6: cancelar/menu para so este efeito e
# devolve a musica do mesmo ponto.
# --- som do estresse S1/S2/S5/S6 (2026-12-30) ---
const ESTRESSE_DESACELERA := 60.0   # S1: pitch comeca a cair
const ESTRESSE_REVERSA := 80.0      # S6: reversa + coracao S2
const PITCH_MUSICA_80 := 0.85
const PITCH_MUSICA_100 := 0.62
const ZUMBIDO_DB_MIN := -52.0       # 1%: quase imperceptivel
## TETO SEGURO do zumbido (S5): player nunca passa de
## -18 dB; arquivo pico -9 dBFS => pico <= -27 dBFS.
const ZUMBIDO_DB_TETO := -18.0
const COOLDOWN_VIOLINO := 4.0
## S2: nivel minimo do coracao. A logica chama
## coracao((estresse-70)/30*0,8+0,2): 80% = nivel 0,467.
## Abaixo disso coracao() desliga (gate na raiz, mesmo
## se o chamador antigo mandar nivel de 70-79%).
const NIVEL_CORACAO_MIN := 0.467
var _estresse_sonoro := 0.0      # alvo lido da logica
var _pitch_musica := 1.0         # suavizado
var _reversa_mix := 0.0          # 0 frente, 1 reversa
var _reversa_ligada := false     # histerese 80 liga/78 desliga
var _player_reversa: AudioStreamPlayer
var _player_zumbido: AudioStreamPlayer
var _player_chiado: AudioStreamPlayer
var _tween_chiado: Tween
var _logica_ref: Node
var _poll_t := 0.0
var _busca_logica_t := 0.0
var _player_desconforto: AudioStreamPlayer
var _tween_desconforto: Tween
var _desconforto_geracao := 0
var _musica_cortada: AudioStreamPlayer

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _criar_barramentos()
    recarregar_prefs()  # volumes/musica das Opcoes, ja no boot
    # streams sob demanda (_stream): abrir o jogo nao le WAV
    for i in 2:
        var p := AudioStreamPlayer.new()
        p.bus = "Musica"
        p.volume_db = -60.0
        add_child(p)
        _players_musica.append(p)
    for i in 10:
        var p := AudioStreamPlayer.new()
        p.bus = "Efeitos"
        add_child(p)
        _pool.append(p)
    # players de ambiente nascem sem stream: o WAV do
    # cozinhando e os ruidos gerados so existem quando usados
    _cozinhando = AudioStreamPlayer.new()
    _cozinhando.bus = "Ambiente"
    _cozinhando.volume_db = -60.0
    add_child(_cozinhando)
    _coracao_timer = Timer.new()
    _coracao_timer.one_shot = true
    _coracao_timer.timeout.connect(_batida)
    add_child(_coracao_timer)
    # player dedicado do sinal T2.6: cancelar/menu para ESTE
    # player sem cacar one-shot no pool (efeitos do jogador
    # nao sao cortados junto)
    _player_sinal = AudioStreamPlayer.new()
    _player_sinal.bus = "Efeitos"
    add_child(_player_sinal)
    # S6/S5/S4: players dedicados sem stream (carrega sob
    # demanda: reversa so pre-carrega aos 70% de estresse)
    _player_reversa = AudioStreamPlayer.new()
    _player_reversa.bus = "Musica"
    _player_reversa.volume_db = -60.0
    add_child(_player_reversa)
    _player_zumbido = AudioStreamPlayer.new()
    _player_zumbido.bus = "Ambiente"
    _player_zumbido.volume_db = -60.0
    add_child(_player_zumbido)
    _player_chiado = AudioStreamPlayer.new()
    _player_chiado.bus = "Efeitos"
    _player_chiado.volume_db = -60.0
    add_child(_player_chiado)

func _criar_barramentos() -> void:
    for nome in ["Musica", "Efeitos", "Ambiente"]:
        if AudioServer.get_bus_index(nome) == -1:
            var idx := AudioServer.bus_count
            AudioServer.add_bus(idx)
            AudioServer.set_bus_name(idx, nome)
            AudioServer.set_bus_send(idx, "Master")

# ---------- opcoes: volume musica x efeitos ----------

## Le user://audio.cfg e aplica nos buses. Chamado no
## _ready e pelo teste (trocar arquivo_prefs + recarregar
## prova a persistencia sem reiniciar o jogo).
func recarregar_prefs() -> void:
    var cfg := ConfigFile.new()
    cfg.load(arquivo_prefs)  # ausente = padroes, sem erro
    _vol_musica = clampf(float(cfg.get_value(
        "audio", "volume_musica", 1.0)), 0.0, 1.0)
    _vol_efeitos = clampf(float(cfg.get_value(
        "audio", "volume_efeitos", 1.0)), 0.0, 1.0)
    _musica_ligada = bool(cfg.get_value(
        "audio", "musica_ligada", true))
    _aplicar_volumes()


func _salvar_prefs() -> void:
    var cfg := ConfigFile.new()
    cfg.load(arquivo_prefs)  # preserva chaves de outros
    cfg.set_value("audio", "volume_musica", _vol_musica)
    cfg.set_value("audio", "volume_efeitos", _vol_efeitos)
    cfg.set_value("audio", "musica_ligada", _musica_ligada)
    cfg.save(arquivo_prefs)


## Ganho de bus, nunca volume_db de player: crossfade e
## volumes medidos seguem intactos por baixo do slider.
## 0 (ou musica desligada) = mute do bus, nao -inf dB.
func _aplicar_volumes() -> void:
    # duck do silencio T2.6 entra POR CIMA do slider em
    # Musica+Ambiente (Efeitos nunca: feedback do jogador e
    # coracao seguem audiveis); slider mexido no meio do
    # duck vale na hora e o retorno (duck=0) cai exatamente
    # no slider novo. Mute (0/desligada) continua mute:
    # duck nunca religa bus desligado.
    _aplicar_bus("Musica", _vol_musica, _musica_ligada,
        _sinal_duck_db)
    _aplicar_bus("Efeitos", _vol_efeitos, true)
    _aplicar_bus("Ambiente", _vol_efeitos, true,
        _sinal_duck_db)


func _aplicar_bus(nome: String, volume: float,
        ligado: bool, duck_db := 0.0) -> void:
    var idx := AudioServer.get_bus_index(nome)
    if idx == -1:
        return
    var mudo := not ligado or volume <= 0.001
    AudioServer.set_bus_mute(idx, mudo)
    if not mudo:
        AudioServer.set_bus_volume_db(idx,
            linear_to_db(volume) + duck_db)


func volume_musica() -> float:
    return _vol_musica


func definir_volume_musica(volume: float) -> void:
    _vol_musica = clampf(volume, 0.0, 1.0)
    _aplicar_volumes()
    _salvar_prefs()


func volume_efeitos() -> float:
    return _vol_efeitos


func definir_volume_efeitos(volume: float) -> void:
    _vol_efeitos = clampf(volume, 0.0, 1.0)
    _aplicar_volumes()
    _salvar_prefs()


func musica_ligada() -> bool:
    return _musica_ligada


## Desligar a musica cala so o bus Musica: o crossfade
## continua por baixo (religar volta audivel na hora, sem
## reiniciar a faixa) e efeitos/ambiente nao sao tocados.
func definir_musica_ligada(ligada: bool) -> void:
    _musica_ligada = ligada
    _aplicar_volumes()
    _salvar_prefs()


## Estado dos buses p/ teste/diagnostico: dB e mute reais
## do AudioServer (prova que musica != efeitos de verdade).
func estado_buses() -> Dictionary:
    var estado := {}
    for nome in ["Musica", "Efeitos", "Ambiente"]:
        var idx := AudioServer.get_bus_index(nome)
        estado[nome] = {
            "db": snappedf(
                AudioServer.get_bus_volume_db(idx), 0.01)
                if idx != -1 else 0.0,
            "mudo": AudioServer.is_bus_mute(idx)
                if idx != -1 else true,
        }
    return estado


## Stream de efeito sob demanda, com cache. null se o
## arquivo ainda nao chegou/sumiu (efeito nao toca, sem
## erro no log). null NAO entra no cache: se o arquivo
## aparecer depois, a proxima chamada carrega.
func _stream(nome: String) -> AudioStream:
    if _streams.has(nome):
        return _streams[nome]
    if not SONS.has(nome) \
            or not ResourceLoader.exists(SONS[nome]):
        return null
    var stream: AudioStream = load(SONS[nome])
    if stream != null:
        _streams[nome] = stream
    return stream


## O arquivo desse som ja esta no projeto? (teste/diagnostico;
## nao carrega o stream)
func tem_som(nome: String) -> bool:
    return SONS.has(nome) \
        and ResourceLoader.exists(SONS[nome])

# ---------- musica ----------

func tocar_musica_menu() -> void:
    _trocar_musica("menu")

func tocar_musica_jogo() -> void:
    _trocar_musica("jogo")

func _trocar_musica(nome: String) -> void:
    cancelar_desconforto_audio()  # corte nao vaza de troca
    _cancelar_reversa()  # S6 nao vaza de troca de faixa
    var atual := _players_musica[_indice_musica]
    if nome == _musica_atual and atual.playing \
            and atual.volume_db > VOLUME_MUSICA - 6.0:
        return  # ja tocando de verdade: nao reinicia
    # Se e a mesma musica mas o player parou/esta mudo (troca
    # interrompida no meio do crossfade), cai aqui e religa:
    # antes o retorno cedo acima deixava o jogo em silencio
    # pra sempre, porque _musica_atual ja dizia o nome certo.
    _musica_atual = nome
    _geracao_musica += 1
    var geracao := _geracao_musica
    if _tween_musica and _tween_musica.is_valid():
        _tween_musica.kill()  # nenhum stop/fade velho sobrevive
    var novo := _players_musica[1 - _indice_musica]
    var velho := _players_musica[_indice_musica]
    _indice_musica = 1 - _indice_musica
    if not _streams_musica.has(nome):
        var stream: AudioStream = load(MUSICAS[nome])
        if stream is AudioStreamOggVorbis:
            (stream as AudioStreamOggVorbis).loop = true
        _streams_musica[nome] = stream
    novo.stream = _streams_musica[nome]
    novo.volume_db = -60.0
    novo.play()
    _tween_musica = create_tween()
    _tween_musica.set_parallel(true)
    _tween_musica.tween_property(novo, "volume_db",
        VOLUME_MUSICA, 1.6)
    if velho.playing:
        _tween_musica.tween_property(velho, "volume_db",
            -60.0, 1.6)
        # para o velho SO se nenhuma troca nova assumiu o
        # player dele no meio do caminho
        _tween_musica.chain().tween_callback(func() -> void:
            if geracao == _geracao_musica \
                    and velho != _players_musica[_indice_musica]:
                velho.stop())

## Estado real da musica p/ teste/diagnostico: nome atual E
## se o player esta tocando audivel (o bug do sumico era
## nome certo com player parado).
func estado_musica() -> Dictionary:
    var p := _players_musica[_indice_musica]
    return {"atual": _musica_atual, "tocando": p.playing,
        "volume_db": snappedf(p.volume_db, 0.1)}

## Voltar ao menu: desliga o que e do jogo (cozinhando, agua,
## coracao, passos) p/ nao vazar som de ambiente no menu, e
## garante a musica do menu tocando.
func ao_voltar_menu() -> void:
    atualizar_estresse_sonoro(0.0)  # S1/S5/S6 neutros
    chiado_tv(false)  # S4 nao vaza p/ o menu
    cancelar_sinal_casa()  # T2.6 nao vaza p/ o menu
    cancelar_desconforto_audio()  # idem desconfortos 2/3
    cozinhando(false)
    parar_ambientes()  # chuva/burburinho/torneira/chuveiro/etc
    coracao(0.0)
    _passo_dist.clear()
    tocar_musica_menu()

func musica_atual() -> String:
    return _musica_atual

# ---------- efeitos ----------

## One-shot pelo nome; pitch_varia sorteia +-3% p/ nao soar
## robo. Retorna se tocou (false = arquivo ausente/pool cheio).
func efeito(nome: String, volume_extra := 0.0,
        pitch_varia := false) -> bool:
    var stream := _stream(nome)
    if stream == null:
        return false
    for p in _pool:
        if not p.playing:
            p.stream = stream
            p.volume_db = float(VOLUMES.get(nome, -8.0)) + volume_extra
            p.pitch_scale = randf_range(0.97, 1.03) \
                if pitch_varia else 1.0
            p.play()
            return true
    return false


## One-shot com cooldown: chamar de novo antes de `segundos`
## nao toca (buzina/miado nao viram spam). O cooldown so
## comeca se o som tocou de verdade.
func efeito_cooldown(nome: String, segundos: float,
        volume_extra := 0.0, pitch_varia := false) -> bool:
    var agora := Time.get_ticks_msec()
    if agora < int(_cooldown_ate.get(nome, 0)):
        return false
    if not efeito(nome, volume_extra, pitch_varia):
        return false
    _cooldown_ate[nome] = agora + int(segundos * 1000.0)
    return true

func campainha() -> void:
    efeito("campainha")

func telefone() -> void:
    efeito("telefone")

## Cozinhando em loop baixo enquanto prepara bebida na bancada
## (ou a logica mandar). Entra/sai com fade p/ nao clicar.
func cozinhando(ligar: bool) -> void:
    if _tween_cozinhando and _tween_cozinhando.is_valid():
        _tween_cozinhando.kill()
    if ligar and _cozinhando.stream == null:
        _cozinhando.stream = _stream("cozinhando")
        if _cozinhando.stream is AudioStreamWAV:
            var wav := _cozinhando.stream as AudioStreamWAV
            wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
            wav.loop_end = int(wav.get_length() * wav.mix_rate)
    if not ligar and not _cozinhando.playing:
        return
    _tween_cozinhando = create_tween()
    if ligar:
        if not _cozinhando.playing:
            _cozinhando.play()
        _tween_cozinhando.tween_property(_cozinhando,
            "volume_db", float(VOLUMES["cozinhando"]), 0.6)
    elif _cozinhando.playing:
        _tween_cozinhando.tween_property(_cozinhando,
            "volume_db", -60.0, 0.6)
        _tween_cozinhando.tween_callback(_cozinhando.stop)

# ---------- ambientes em loop (sons do Lukas) ----------

## Loop ambiente nomeado com fade de entrada/saida, um player
## dedicado por nome (criado sob demanda, sem stream ate
## ligar). Idempotente: ligar de novo nao reinicia, so ajusta
## o volume se mudou; desligar sai com fade e para. OGG ganha
## loop=true, WAV loop forward no stream. volume_db=999 usa
## VOLUMES[nome]. Arquivo ausente: registra o pedido mas nao
## toca (ambiente_tocando() continua false, sem erro).
func ambiente(nome: String, ligar: bool,
        volume_db := 999.0, em_loop := true,
        fade := 0.8) -> void:
    if not _ambientes.has(nome):
        if not ligar:
            return
        var p := AudioStreamPlayer.new()
        p.bus = "Ambiente"
        p.volume_db = -60.0
        add_child(p)
        _ambientes[nome] = {"player": p, "tween": null,
            "ligado": false, "geracao": 0, "alvo": -60.0}
    var amb: Dictionary = _ambientes[nome]
    var player: AudioStreamPlayer = amb["player"]
    var alvo := float(VOLUMES.get(nome, -14.0)) \
        if volume_db > 900.0 else volume_db
    # idempotente de verdade: poll repetido (chuva a cada
    # 0,25 s) nao mata o fade em andamento nem reinicia o
    # fade de saida -- so volume novo de verdade retweensa
    if ligar and bool(amb["ligado"]) and player.playing \
            and absf(float(amb["alvo"]) - alvo) < 0.4:
        return
    if not ligar and not bool(amb["ligado"]):
        return
    amb["alvo"] = alvo
    amb["geracao"] = int(amb["geracao"]) + 1
    var geracao := int(amb["geracao"])
    if amb["tween"] and (amb["tween"] as Tween).is_valid():
        (amb["tween"] as Tween).kill()
    amb["tween"] = null
    if ligar:
        amb["ligado"] = true
        if player.stream == null:
            player.stream = _stream(nome)
            if player.stream is AudioStreamOggVorbis:
                (player.stream as AudioStreamOggVorbis).loop = \
                    em_loop
            elif player.stream is AudioStreamWAV and em_loop:
                var wav := player.stream as AudioStreamWAV
                wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
                wav.loop_end = int(wav.get_length()
                    * wav.mix_rate)
        if player.stream == null:
            return  # arquivo ainda nao chegou: pedido guardado
        if not player.playing:
            player.volume_db = -60.0
            player.play()
        var tw := create_tween()
        tw.tween_property(player, "volume_db", alvo, fade)
        amb["tween"] = tw
    else:
        amb["ligado"] = false
        if not player.playing:
            return
        var tw := create_tween()
        tw.tween_property(player, "volume_db", -60.0, fade)
        tw.tween_callback(func() -> void:
            # so para se ninguem religou no meio do fade
            if int(amb["geracao"]) == geracao \
                    and not bool(amb["ligado"]):
                player.stop())
        amb["tween"] = tw


## Estado real: pedido ligado E player tocando (arquivo
## ausente ou fade de saida = false).
func ambiente_tocando(nome: String) -> bool:
    if not _ambientes.has(nome):
        return false
    var amb: Dictionary = _ambientes[nome]
    return bool(amb["ligado"]) \
        and (amb["player"] as AudioStreamPlayer).playing


## Desliga todos os ambientes (voltar ao menu, trocar de
## cena): nenhum loop vaza p/ onde nao pertence.
func parar_ambientes() -> void:
    for nome in _ambientes.keys():
        ambiente(nome, false, 999.0, true, 0.4)


## Agua da pia: loop do torneira.ogg do Lukas com fade.
## Chamador (casa_interativa._ao_mudar_agua) manda o volume
## da pia (-15) -- nunca o barulho alto do som gerado
## removido. O chuveiro tem som proprio, abaixo.
func agua(ligar: bool, volume_db := -15.0) -> void:
    ambiente("torneira", ligar, volume_db)


## Chuveiro: chuveiro.ogg derivado da chuva do Lukas
## (trecho 32-46 s da fonte dele, lowpass 4,2 kHz x2 +
## highpass 180 Hz, nivel abaixo da chuva, loop seamless
## de 12 s) em player proprio com fade -- pia e chuveiro
## ligados juntos somam os dois loops, cada um no seu.
func chuveiro(ligar: bool) -> void:
    ambiente("chuveiro", ligar)


func chuveiro_tocando() -> bool:
    return ambiente_tocando("chuveiro")


## Alguma agua correndo no banheiro (pia ou chuveiro)?
func agua_tocando() -> bool:
    return ambiente_tocando("torneira") \
        or ambiente_tocando("chuveiro")


## Chuva ambiente (chuva.ogg do Lukas) enquanto chuva_ativa()
## no chuva_lista_tempo: volume segue a intensidade (0..1)
## entre -19 e -15 dB, sempre abaixo da musica de fundo.
func chuva(ligar: bool, intensidade := 0.6) -> void:
    ambiente("chuva", ligar,
        lerpf(-19.0, -15.0, clampf(intensidade, 0.0, 1.0)),
        true, 1.2)


func chuva_tocando() -> bool:
    return ambiente_tocando("chuva")


## Burburinho dentro do Mercadao (loop baixo); fora da porta
## e na volta pra casa quem chama desliga.
func mercado_burburinho(ligar: bool) -> void:
    ambiente("mercado_burburinho", ligar)


## Micro-ondas funcionando (loop) enquanto esquenta; o bip
## de pronto e one-shot via efeito("microondas_bip").
func microondas_funcionando(ligar: bool) -> void:
    ambiente("microondas_funcionando", ligar,
        999.0, true, 0.35)


## Carro do taxi chegando/partindo: player dedicado SEM loop
## (o clipe toca uma vez e pode ser cortado com fade na
## chegada/dispensa); religar depois de terminar toca de novo.
func taxi_carro(ligar: bool) -> void:
    ambiente("taxi_carro", ligar, 999.0, false, 0.45)


## Buzina curta na chegada, uma vez (cooldown anti-spam:
## chegada na rua + chegada no mercado em sequencia nao
## buzinam duas vezes).
func taxi_buzina() -> bool:
    return efeito_cooldown("taxi_buzina",
        COOLDOWN_TAXI_BUZINA)


## Miado com parcimonia: cooldown longo (45 s) -- encher a
## tigela chama, mas o gato nao mia em loop irritante.
func gato_miado() -> bool:
    return efeito_cooldown("gato_miado",
        COOLDOWN_GATO_MIADO, 0.0, true)


## Descarga do vaso: toca descarga.wav do Lukas e conta o uso.
func descarga() -> void:
    _descarga_vezes += 1
    efeito("descarga")

func descarga_vezes() -> int:
    return _descarga_vezes

## Som do vaso/chuveiro ligado? Agora sim, com os arquivos
## do Lukas (o gerado continua removido). (teste/regressao)
func som_vaso_chuveiro_ligado() -> bool:
    return SOM_VASO_E_CHUVEIRO

## Coracao p/ estresse: nivel 0 desliga; 0..1 acelera
## de ~55 p/ ~115 bpm e sobe o volume. S2 (Lukas
## 2026-12-30): so dispara a partir de 80% -- nivel
## abaixo de NIVEL_CORACAO_MIN (o que a logica mandava
## entre 70-79%) desliga em vez de bater cedo. Dev
## tecla 3 (0,7) segue funcionando.
func coracao(nivel: float) -> void:
    _coracao_nivel = clampf(nivel, 0.0, 1.0)
    if _coracao_nivel < NIVEL_CORACAO_MIN:
        _coracao_nivel = 0.0
    if _coracao_nivel <= 0.01:
        _coracao_timer.stop()
    elif _coracao_timer.is_stopped():
        _batida()

func _batida() -> void:
    if _coracao_nivel <= 0.01:
        return
    efeito("coracao", lerpf(-8.0, 2.0, _coracao_nivel))
    var bpm := lerpf(55.0, 115.0, _coracao_nivel)
    _coracao_timer.start(60.0 / bpm)

## Passo por distancia: chamar todo frame com a velocidade
## horizontal; toca a cada `passada` metros, volume pela
## velocidade (correr = mais alto e mais frequente).
func passo(id: String, velocidade: float, delta: float,
        passada := 0.62, volume_extra := 0.0) -> void:
    if velocidade < 0.25:
        _passo_dist[id] = passada * 0.6  # primeiro passo logo
        return
    var d: float = _passo_dist.get(id, 0.0) + velocidade * delta
    if d >= passada:
        d = 0.0
        var vol := volume_extra + clampf(
            (velocidade - 1.6) * 2.2, -3.0, 3.0)
        efeito("passo", vol, true)
    _passo_dist[id] = d

# ---------- som do estresse S1/S2/S5/S6/S7 ----------
## Curvas puras (teste sem cena): pitch da musica do dia
## e volume do zumbido por estresse 0..100.

static func pitch_musica_para_estresse(
        estresse: float) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    if e <= ESTRESSE_DESACELERA:
        return 1.0
    if e <= ESTRESSE_REVERSA:
        return lerpf(1.0, PITCH_MUSICA_80,
            (e - ESTRESSE_DESACELERA)
            / (ESTRESSE_REVERSA - ESTRESSE_DESACELERA))
    return lerpf(PITCH_MUSICA_80, PITCH_MUSICA_100,
        (e - ESTRESSE_REVERSA) / (100.0 - ESTRESSE_REVERSA))


## S5: -60 (mudo) abaixo de 1%; -52 dB em 1% subindo
## exponencial ate o TETO SEGURO ZUMBIDO_DB_TETO em 100%.
static func zumbido_db_para_estresse(
        estresse: float) -> float:
    var e := clampf(estresse, 0.0, 100.0)
    if e < 1.0:
        return -60.0
    return lerpf(ZUMBIDO_DB_MIN, ZUMBIDO_DB_TETO,
        pow((e - 1.0) / 99.0, 1.6))


## Alvo de estresse sonoro (integracao/teste podem mandar
## direto; o poll da logica manda sozinho no jogo).
func atualizar_estresse_sonoro(estresse: float) -> void:
    _estresse_sonoro = clampf(estresse, 0.0, 100.0)


## S2 pelo estresse direto: abaixo de 80% desliga.
func coracao_estresse(estresse: float) -> void:
    if estresse < ESTRESSE_REVERSA:
        coracao(0.0)
    else:
        coracao(lerpf(NIVEL_CORACAO_MIN, 1.0,
            clampf((estresse - ESTRESSE_REVERSA) / 20.0,
                0.0, 1.0)))


## S7: sting de violino de terror a cada anomalia/
## desconforto (sintetizado, cooldown anti-spam).
## intensidade 0,5/1 escala o volume; 0 = nada.
func violino_terror(intensidade := 1.0) -> bool:
    if intensidade <= 0.0:
        return false
    return efeito_cooldown("violino_terror",
        COOLDOWN_VIOLINO,
        lerpf(-6.0, 2.0, clampf(intensidade, 0.0, 1.0)))


## S4: chiado de TV (estatica em loop) com fade; quem
## encena o Final 1 dirige volume pelo roteiro, aqui e a
## API generica. volume_db tem teto -10 (estatica nao
## estoura ouvido junto do choro).
func chiado_tv(ligar: bool, volume_db := -18.0) -> void:
    if _tween_chiado and _tween_chiado.is_valid():
        _tween_chiado.kill()
    if ligar:
        if _player_chiado.stream == null:
            _player_chiado.stream = _stream("chiado_tv")
            if _player_chiado.stream is AudioStreamOggVorbis:
                (_player_chiado.stream as AudioStreamOggVorbis) \
                    .loop = true
        if _player_chiado.stream == null:
            return
        if not _player_chiado.playing:
            _player_chiado.volume_db = -60.0
            _player_chiado.play()
        _tween_chiado = create_tween()
        _tween_chiado.tween_property(_player_chiado,
            "volume_db", minf(volume_db, -10.0), 0.8)
    elif _player_chiado.playing:
        _tween_chiado = create_tween()
        _tween_chiado.tween_property(_player_chiado,
            "volume_db", -60.0, 0.8)
        _tween_chiado.tween_callback(_player_chiado.stop)


func estado_som_estresse() -> Dictionary:
    return {
        "estresse": _estresse_sonoro,
        "pitch_musica": snappedf(_pitch_musica, 0.001),
        "reversa_mix": snappedf(_reversa_mix, 0.001),
        "reversa_tocando": _player_reversa != null
            and _player_reversa.playing,
        "zumbido_db": snappedf(_player_zumbido.volume_db,
            0.1) if _player_zumbido else -60.0,
        "zumbido_tocando": _player_zumbido != null
            and _player_zumbido.playing,
        "zumbido_teto_db": ZUMBIDO_DB_TETO,
        "chiado_tocando": _player_chiado != null
            and _player_chiado.playing,
        "coracao_nivel": _coracao_nivel}


## Poll 10 Hz: le o estresse da logica (auto-conexao,
## sem tocar logica_dia/main) e suaviza pitch/mix/
## zumbido. Sem logica ativa (menu/suite) = neutro.
## Custo: 1 leitura de dicionario a cada 0,1 s.
func _process(delta: float) -> void:
    _poll_t += delta
    if _poll_t < 0.1:
        return
    var passo := _poll_t
    _poll_t = 0.0
    _ler_estresse_da_logica(passo)
    _aplicar_som_estresse(passo)


func _ler_estresse_da_logica(passo: float) -> void:
    if _logica_ref == null \
            or not is_instance_valid(_logica_ref):
        _logica_ref = null
        _busca_logica_t -= passo
        if _busca_logica_t > 0.0:
            return
        _busca_logica_t = 1.0  # procura no maximo 1x/s
        _logica_ref = _achar_logica(get_tree().root)
        if _logica_ref == null:
            return
    if bool(_logica_ref.get("ativo")):
        var mae: Dictionary = _logica_ref.get("mae")
        atualizar_estresse_sonoro(
            float(mae.get("estresse", 0.0)))
    else:
        atualizar_estresse_sonoro(0.0)


func _achar_logica(no: Node) -> Node:
    if no == null:
        return null
    var script = no.get_script()
    if script != null and script.resource_path \
            == "res://logica_dia.gd":
        return no
    for filho in no.get_children():
        var achado := _achar_logica(filho)
        if achado != null:
            return achado
    return null


func _aplicar_som_estresse(passo: float) -> void:
    var e := _estresse_sonoro
    var na_musica_jogo := _musica_atual == "jogo"
    # S1/S6 pitch (menu sempre 1,0)
    var pitch_alvo := pitch_musica_para_estresse(e) \
        if na_musica_jogo else 1.0
    _pitch_musica = lerpf(_pitch_musica, pitch_alvo,
        1.0 - exp(-1.5 * passo))
    for p in _players_musica:
        p.pitch_scale = _pitch_musica
    _player_reversa.pitch_scale = _pitch_musica
    # S6 reversa: histerese 80 liga / 78 desliga, mix
    # anda 0,4/s (crossfade ~2,5 s, sem clique)
    if e >= ESTRESSE_REVERSA:
        _reversa_ligada = true
    elif e < ESTRESSE_REVERSA - 2.0:
        _reversa_ligada = false
    if not na_musica_jogo:
        _reversa_ligada = false
    var mix_alvo := 1.0 if _reversa_ligada else 0.0
    # pre-carrega a reversa aos 70% (sem hitch aos 80)
    if e >= 70.0 and na_musica_jogo \
            and _player_reversa.stream == null:
        _carregar_reversa()
    if mix_alvo > 0.0 and _reversa_mix <= 0.0 \
            and not _player_reversa.playing:
        _iniciar_reversa()
    if _reversa_mix != mix_alvo:
        _reversa_mix = move_toward(_reversa_mix, mix_alvo,
            0.4 * passo)
        _aplicar_mix_reversa()
    # S5 zumbido
    var zdb_alvo := zumbido_db_para_estresse(e)
    if zdb_alvo > -59.0:
        if _player_zumbido.stream == null:
            _player_zumbido.stream = _stream(
                "zumbido_estresse")
            if _player_zumbido.stream \
                    is AudioStreamOggVorbis:
                (_player_zumbido.stream
                    as AudioStreamOggVorbis).loop = true
        if _player_zumbido.stream != null:
            if not _player_zumbido.playing:
                _player_zumbido.volume_db = -60.0
                _player_zumbido.play()
            _player_zumbido.volume_db = lerpf(
                _player_zumbido.volume_db, zdb_alvo,
                1.0 - exp(-1.2 * passo))
            # timbre sobe junto (0,9 -> 1,25): o
            # insuportavel e frequencia, nao volume
            _player_zumbido.pitch_scale = lerpf(0.9, 1.25,
                clampf(e / 100.0, 0.0, 1.0))
    elif _player_zumbido.playing:
        _player_zumbido.volume_db = lerpf(
            _player_zumbido.volume_db, -60.0,
            1.0 - exp(-2.0 * passo))
        if _player_zumbido.volume_db < -55.0:
            _player_zumbido.stop()


func _carregar_reversa() -> void:
    if not _streams_musica.has("jogo_reversa"):
        if not ResourceLoader.exists(
                MUSICAS["jogo_reversa"]):
            return
        var stream: AudioStream = load(
            MUSICAS["jogo_reversa"])
        if stream is AudioStreamOggVorbis:
            (stream as AudioStreamOggVorbis).loop = true
        _streams_musica["jogo_reversa"] = stream
    _player_reversa.stream = _streams_musica["jogo_reversa"]


func _iniciar_reversa() -> void:
    _carregar_reversa()
    if _player_reversa.stream == null:
        _reversa_ligada = false
        return
    # entra no ponto espelhado da faixa da frente:
    # reversa[pos] = frente[duracao - pos]
    var frente := _players_musica[_indice_musica]
    var duracao := _player_reversa.stream.get_length()
    var pos := clampf(duracao
        - frente.get_playback_position(), 0.0,
        maxf(duracao - 0.1, 0.0))
    _player_reversa.volume_db = -60.0
    _player_reversa.play(pos)


## Crossfade equal-power frente<->reversa. So escreve
## volume com mix>0 e sem tween de troca de faixa
## rodando (o tween do menu<->jogo manda no volume).
func _aplicar_mix_reversa() -> void:
    var frente := _players_musica[_indice_musica]
    if _reversa_mix <= 0.0:
        # para a reversa SEMPRE (mesmo com tween de
        # troca rodando: era reversa vazando audivel)
        if _player_reversa.playing:
            _player_reversa.stop()
        if _musica_atual == "jogo" and frente.playing \
                and not (_tween_musica
                    and _tween_musica.is_valid()
                    and _tween_musica.is_running()):
            frente.volume_db = VOLUME_MUSICA
        return
    var ganho_frente := cos(_reversa_mix * PI / 2.0)
    var ganho_reversa := sin(_reversa_mix * PI / 2.0)
    # volume da frente e do tween durante a troca; o
    # da reversa e sempre nosso
    if not (_tween_musica and _tween_musica.is_valid()
            and _tween_musica.is_running()):
        frente.volume_db = VOLUME_MUSICA + linear_to_db(
            maxf(ganho_frente, 0.001))
    _player_reversa.volume_db = VOLUME_MUSICA - 2.0 \
        + linear_to_db(maxf(ganho_reversa, 0.001))


func _cancelar_reversa() -> void:
    _reversa_ligada = false
    _reversa_mix = 0.0
    if _player_reversa and _player_reversa.playing:
        _player_reversa.stop()

# ---------- T2.6: sinais sonoros da casa (A/B inerte) ----------

func variantes_sinal_casa() -> Array:
    return VARIANTES_SINAL_CASA.duplicate()


## Gate de campanha: nasce DESLIGADO. So o supervisor liga,
## depois de o Lukas aprovar variante/volume no ouvido e a
## integracao definir gatilho+protecoes. Nao persiste.
func definir_sinal_casa_aprovado(aprovado: bool) -> void:
    _sinal_casa_aprovado = aprovado
    if not aprovado:
        cancelar_sinal_casa()


func sinal_casa_aprovado() -> bool:
    return _sinal_casa_aprovado


## Acessibilidade: so 1 / 0.5 / 0 (snap). 0 = nenhum sinal,
## nem pelo caminho de teste com intensidade explicita 0.
func definir_intensidade_sinal_casa(intensidade: float) -> void:
    _sinal_intensidade = snappedf(
        clampf(intensidade, 0.0, 1.0), 0.5)
    if _sinal_intensidade <= 0.01:
        cancelar_sinal_casa()


func intensidade_sinal_casa() -> float:
    return _sinal_intensidade


## Caminho de CAMPANHA (integracao futura): gate desligado
## ou intensidade 0 = nao faz nada e retorna false.
func sinal_casa(variante: String) -> bool:
    if not _sinal_casa_aprovado:
        return false
    return _disparar_sinal_casa(variante,
        _sinal_intensidade, false)


## Caminho A/B dev/teste EXPLICITO: ignora o gate (e o
## cooldown, se pedido, p/ audicionar variantes em
## sequencia), nunca a intensidade 0 nem o um-por-vez.
## Nada no jogo chama isto sozinho.
func sinal_casa_teste(variante: String,
        intensidade := 1.0,
        ignorar_cooldown := false) -> bool:
    return _disparar_sinal_casa(variante, intensidade,
        ignorar_cooldown)


## Cancela limpo: mata o tween (atrasado nunca toca), para
## o player dedicado e devolve o duck a 0 na hora (buses
## voltam ao slider). Cooldown e MANTIDO de proposito:
## sair e voltar nao vira jeito de repetir o sinal.
func cancelar_sinal_casa() -> void:
    _sinal_geracao += 1
    if _tween_sinal and _tween_sinal.is_valid():
        _tween_sinal.kill()
    _tween_sinal = null
    _sinal_ativo = false
    _sinal_variante = ""
    if _player_sinal and _player_sinal.playing:
        _player_sinal.stop()
    if _sinal_duck_db != 0.0:
        _definir_duck_sinal(0.0)


func estado_sinal_casa() -> Dictionary:
    return {
        "aprovado": _sinal_casa_aprovado,
        "intensidade": _sinal_intensidade,
        "ativo": _sinal_ativo,
        "variante": _sinal_variante,
        "duck_db": snappedf(_sinal_duck_db, 0.01),
        "tocando": _player_sinal != null
            and _player_sinal.playing,
        "cooldown_restante_s": maxf(0.0,
            float(_sinal_cooldown_ate
                - Time.get_ticks_msec()) / 1000.0),
    }


func _definir_duck_sinal(duck_db: float) -> void:
    _sinal_duck_db = clampf(duck_db, -24.0, 0.0)
    _aplicar_volumes()


func _encerrar_sinal_casa(geracao: int) -> void:
    if geracao != _sinal_geracao:
        return
    _sinal_ativo = false
    _sinal_variante = ""
    _tween_sinal = null
    if _player_sinal and _player_sinal.playing:
        _player_sinal.stop()
    if _sinal_duck_db != 0.0:
        _definir_duck_sinal(0.0)


## Som existente por variante ("" = silencio, sem stream).
## agua reaproveita torneira.ogg do Lukas; o corte/fade e
## do player dedicado, o ambiente "torneira" de verdade
## nao e ligado nem desligado por aqui.
func _som_do_sinal(variante: String) -> String:
    match variante:
        "campainha_distante", "campainha_atrasada":
            return "campainha"
        "telefone_distante", "telefone_atrasado":
            return "telefone"
        "agua_fora_de_lugar":
            return "torneira"
    return ""


func _disparar_sinal_casa(variante: String,
        intensidade_bruta: float,
        ignorar_cooldown: bool) -> bool:
    var intensidade := snappedf(
        clampf(intensidade_bruta, 0.0, 1.0), 0.5)
    if intensidade <= 0.01:
        return false
    if not variante in VARIANTES_SINAL_CASA:
        return false
    if _sinal_ativo:
        return false  # um por vez, sempre
    var agora := Time.get_ticks_msec()
    if not ignorar_cooldown and agora < _sinal_cooldown_ate:
        return false
    var som := _som_do_sinal(variante)
    var stream: AudioStream = null
    if som != "":
        stream = _stream(som)
        if stream == null:
            return false  # sem arquivo: nada, sem cooldown
    _sinal_ativo = true
    _sinal_variante = variante
    _sinal_geracao += 1
    var geracao := _sinal_geracao
    _sinal_cooldown_ate = agora \
        + int(COOLDOWN_SINAL_CASA * 1000.0)
    _tween_sinal = create_tween()
    if variante == "silencio_casa":
        # duck -8 dB (0.5) / -16 dB (1) em Musica+Ambiente,
        # segura ~2 s e retorna sozinho: retorno e parte do
        # mesmo tween, nao depende de quem chamou
        var alvo := -16.0 * intensidade
        _tween_sinal.tween_method(_definir_duck_sinal,
            0.0, alvo, 0.7)
        _tween_sinal.tween_interval(2.0)
        _tween_sinal.tween_method(_definir_duck_sinal,
            alvo, 0.0, 1.4)
        _tween_sinal.tween_callback(
            _encerrar_sinal_casa.bind(geracao))
        return true
    # volumes relativos ao normal de cada som (VOLUMES):
    # distante/atrasado bem abaixo do uso de verdade, pitch
    # so um fio abaixo; agua sem pitch (o estranho e o
    # contexto, nao o timbre). Julgamento final: ouvido dele.
    var extra := 0.0
    var pitch := 1.0
    var atraso := 0.0
    match variante:
        "campainha_distante", "campainha_atrasada":
            extra = lerpf(-16.0, -10.0, intensidade)
            pitch = lerpf(0.97, 0.93, intensidade)
            atraso = 1.8 if variante.ends_with("atrasada") \
                else 0.0
        "telefone_distante", "telefone_atrasado":
            extra = lerpf(-15.0, -9.0, intensidade)
            pitch = lerpf(0.98, 0.94, intensidade)
            atraso = 2.2 if variante.ends_with("atrasado") \
                else 0.0
        "agua_fora_de_lugar":
            extra = lerpf(-14.0, -8.0, intensidade)
    var volume := float(VOLUMES.get(som, -8.0)) + extra
    if atraso > 0.0:
        _tween_sinal.tween_interval(atraso)
    _tween_sinal.tween_callback(func() -> void:
        if geracao != _sinal_geracao:
            return
        _player_sinal.stream = stream
        _player_sinal.pitch_scale = pitch
        _player_sinal.volume_db = -60.0 \
            if variante == "agua_fora_de_lugar" else volume
        _player_sinal.play())
    if variante == "agua_fora_de_lugar":
        # trecho curto com fade in/out e stop garantido:
        # o arquivo tem 7,5 s e pode estar em loop no cache
        # (ambiente da pia), aqui ele NUNCA fica tocando
        _tween_sinal.tween_property(_player_sinal,
            "volume_db", volume, 0.5)
        _tween_sinal.tween_interval(1.4)
        _tween_sinal.tween_property(_player_sinal,
            "volume_db", -60.0, 0.6)
    else:
        _tween_sinal.tween_interval(
            stream.get_length() / pitch + 0.1)
    _tween_sinal.tween_callback(
        _encerrar_sinal_casa.bind(geracao))
    return true

# ---------- desconfortos 2/3 (catalogo T1.1) ----------
## Encenacao preparada p/ decisao/A/B do Lukas; os itens
## seguem aprovado=false no motor_inconsistencia.gd, so
## o forcar_para_teste (dev) chega aqui. Nenhum som novo:
## so o bip de micro-ondas que o Lukas ja colocou.

## 2 som_outro_comodo: bip 1x, abafado como do comodo
## vizinho (bem abaixo do bip real no mesmo comodo:
## -8 dB -> -22/-28 dB conforme intensidade), pitch
## levemente baixo, teto duracao_s (<=3 s; o arquivo tem
## 2,7 s). Nao liga micro-ondas nem muda estado nenhum.
func desconforto_som_outro_comodo(duracao_s: float,
        intensidade: float) -> bool:
    if duracao_s <= 0.0 or intensidade <= 0.0:
        return false
    var stream := _stream("microondas_bip")
    if stream == null:
        return false
    cancelar_desconforto_audio()
    if _player_desconforto == null:
        _player_desconforto = AudioStreamPlayer.new()
        _player_desconforto.bus = "Efeitos"
        add_child(_player_desconforto)
    _desconforto_geracao += 1
    var geracao := _desconforto_geracao
    _player_desconforto.stream = stream
    _player_desconforto.volume_db = float(
        VOLUMES["microondas_bip"]) \
        + (-14.0 if intensidade >= 1.0 else -20.0)
    _player_desconforto.pitch_scale = 0.94
    _player_desconforto.play()
    _tween_desconforto = create_tween()
    _tween_desconforto.tween_interval(minf(duracao_s,
        stream.get_length() / 0.94 + 0.05))
    _tween_desconforto.tween_callback(func() -> void:
        if geracao == _desconforto_geracao:
            _player_desconforto.stop())
    return true


## 3 musica_corta: silencio de ate duracao_s (<=2 s) na
## musica da casa, retomando do MESMO ponto
## (stream_paused preserva a posicao; nao reinicia a
## faixa). So com a musica do jogo tocando; menu, musica
## parada ou ja cortada = recusa. Nenhum outro player
## (efeito/ambiente/coracao) e tocado.
func desconforto_musica_corta(duracao_s: float) -> bool:
    if duracao_s <= 0.0 or _musica_atual != "jogo":
        return false
    var p := _players_musica[_indice_musica]
    if not p.playing or p.stream_paused:
        return false
    cancelar_desconforto_audio()
    _desconforto_geracao += 1
    var geracao := _desconforto_geracao
    _musica_cortada = p
    p.stream_paused = true
    _tween_desconforto = create_tween()
    _tween_desconforto.tween_interval(duracao_s)
    _tween_desconforto.tween_callback(func() -> void:
        if geracao == _desconforto_geracao \
                and is_instance_valid(_musica_cortada):
            _musica_cortada.stream_paused = false
            _musica_cortada = null)
    return true


## Saida limpa imediata dos dois: para o bip abafado e
## devolve a musica do ponto em que cortou. Idempotente;
## chamado no encerrar da encenacao, troca de musica e
## volta ao menu (nada fica pausado preso).
func cancelar_desconforto_audio() -> void:
    _desconforto_geracao += 1
    if _tween_desconforto and _tween_desconforto.is_valid():
        _tween_desconforto.kill()
    if _player_desconforto and _player_desconforto.playing:
        _player_desconforto.stop()
    if is_instance_valid(_musica_cortada):
        _musica_cortada.stream_paused = false
    _musica_cortada = null


func estado_desconforto_audio() -> Dictionary:
    var p := _players_musica[_indice_musica] \
        if not _players_musica.is_empty() else null
    return {
        "som_tocando": _player_desconforto != null \
            and _player_desconforto.playing,
        "som_volume_db": _player_desconforto.volume_db \
            if _player_desconforto else 0.0,
        "musica_cortada": _musica_cortada != null,
        "musica_atual": _musica_atual,
        "musica_tocando": p != null and p.playing,
        "musica_pausada": p != null and p.stream_paused,
        "musica_posicao_s": p.get_playback_position() \
            if p else 0.0}

# ---------- p/ teste ----------

func barramentos() -> Array:
    var nomes := []
    for i in AudioServer.bus_count:
        nomes.append(AudioServer.get_bus_name(i))
    return nomes

## Total de arquivos de som que o codigo espera (SONS +
## MUSICAS); streams_carregados() conta quantos ja existem.
func sons_esperados() -> int:
    return SONS.size() + MUSICAS.size()


func streams_carregados() -> int:
    # conta os streams DISPONIVEIS sem carregar nenhum:
    # carregar as 2 musicas so pra contar pesava a abertura
    var n := 0
    for nome in SONS:
        if ResourceLoader.exists(SONS[nome]):
            n += 1
    for nome in MUSICAS:
        if ResourceLoader.exists(MUSICAS[nome]):
            n += 1
    return n
