extends CanvasLayer
## F1 (Lista 2) — overlay de performance opcional, desligado por
## padrao (custo zero desligado: sem _process, sem medir render).
##
## Tecla F3 liga/desliga no jogo e no menu. Mostra o lugar atual
## (menu/sala/cozinha/quarto/area comum/mercado), FPS (atual e o
## minimo desde que ligou -- desligar e religar zera o minimo),
## tempo de frame, draw calls, tris/primitivas, objetos, CPU
## (process/physics), GPU/CPU de render (medidos so com o overlay
## ligado), VRAM, scaling 3D e tamanho da janela. P0.3: e o
## instrumento pra medir no notebook do Lukas, lugar por lugar
## (roteiro e tabela em MEDICAO_PERFORMANCE.md).
##
## Medicao das 3 cenas fixas (roteiro em MEDICAO_PERFORMANCE.md):
##   -- --medir=sala | --medir=cozinha | --medir=menu
## encena a vista, aquece, amostra alguns segundos e imprime uma
## linha MEDICAO_F1 {...} com medias/minimos, depois fecha. Quem
## encena a vista e o main/menu; aqui mora a amostragem.
##
## API: alternar(), definir_visivel(bool), medidas() -> Dictionary,
## lugar_atual() -> String
##
## Lugar atual sem invadir logica (so leitura, 4x/s com o overlay
## ligado): menu se o pai e a tela de titulo; mercado se o Jogador
## esta na regiao do Mercadao (origem 60,60 em pedidos_filhas.gd);
## senao pergunta o comodo ao main (_comodo_atual, se existir) e
## traduz o nome. Nenhum arquivo de logica e editado por isto.

const TECLA := KEY_F3
const ModoDev := preload("res://modo_dev.gd")  # N13
const ATUALIZA_A_CADA := 0.25  # s; overlay nao precisa de 60 Hz
const ORIGEM_MERCADO := Vector2(60.0, 60.0)  # x,z (pedidos_filhas)
const NOMES_LUGAR := {
    "sala": "sala", "cozinha": "cozinha", "corredor": "corredor",
    "banheiro": "banheiro", "quarto_principal": "quarto principal",
    "quarto_2": "quarto 2", "exterior": "area comum / exterior",
}

var _rotulo: Label
var _fundo: PanelContainer
var _acumulado := 0.0
var _jogador: Node3D  # cache preguicoso, so p/ ler a posicao
var _fps_min := -1.0  # minimo desde que ligou (-1 = ainda nao)
var _tempo_ligado := 0.0


func _ready() -> void:
    layer = 20  # acima de HUD/pausa
    _fundo = PanelContainer.new()
    _fundo.position = Vector2(10, 10)
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.05, 0.04, 0.10, 0.82)
    estilo.border_color = Color(0.62, 0.35, 0.95, 0.9)  # roxo neon
    estilo.set_border_width_all(2)
    estilo.set_corner_radius_all(10)
    estilo.set_content_margin_all(10)
    _fundo.add_theme_stylebox_override("panel", estilo)
    _fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_fundo)
    _rotulo = Label.new()
    _rotulo.add_theme_font_size_override("font_size", 16)
    _rotulo.add_theme_color_override("font_color",
        Color(0.92, 0.98, 1.0))
    _rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fundo.add_child(_rotulo)
    definir_visivel(OS.get_cmdline_user_args().has("--overlay"))


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo \
            and event.keycode == TECLA \
            and ModoDev.explicito():
        alternar()
        get_viewport().set_input_as_handled()


func alternar() -> void:
    definir_visivel(not _fundo.visible)


func esta_visivel() -> bool:
    return _fundo != null and _fundo.visible


func definir_visivel(v: bool) -> void:
    if _fundo == null:
        return
    _fundo.visible = v
    set_process(v)
    # medir tempo de render so com o overlay ligado (custo zero fora)
    RenderingServer.viewport_set_measure_render_time(
        get_viewport().get_viewport_rid(), v)
    if v:
        _fps_min = -1.0  # religar zera o minimo: um lugar por vez
        _tempo_ligado = 0.0
        _atualizar()


## Nome do lugar onde o jogador esta, so leitura (ver cabecalho).
func lugar_atual() -> String:
    var pai := get_parent()
    if pai == null or pai is Control:
        return "menu"
    if _jogador == null or not is_instance_valid(_jogador):
        _jogador = pai.get_node_or_null("Jogador") as Node3D
    if _jogador != null:
        var p := _jogador.global_position
        if p.x > ORIGEM_MERCADO.x - 20.0 \
                and p.z > ORIGEM_MERCADO.y - 20.0:
            return "mercado (fora)" if p.z > ORIGEM_MERCADO.y + 0.5 \
                else "mercado"
    if pai.has_method("_comodo_atual"):
        var comodo := String(pai.call("_comodo_atual"))
        return String(NOMES_LUGAR.get(comodo, comodo))
    return "jogo"


func medidas() -> Dictionary:
    var vp := get_viewport()
    var rid := vp.get_viewport_rid()
    return {
        "lugar": lugar_atual(),
        "fps": Engine.get_frames_per_second(),
        "fps_min": _fps_min,
        "frame_ms": 1000.0 / maxf(1.0,
            float(Engine.get_frames_per_second())),
        "draw_calls": int(Performance.get_monitor(
            Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
        "primitivas": int(Performance.get_monitor(
            Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
        "objetos": int(Performance.get_monitor(
            Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
        "cpu_processo_ms": Performance.get_monitor(
            Performance.TIME_PROCESS) * 1000.0,
        "cpu_fisica_ms": Performance.get_monitor(
            Performance.TIME_PHYSICS_PROCESS) * 1000.0,
        "cpu_render_ms":
            RenderingServer.viewport_get_measured_render_time_cpu(rid),
        "gpu_render_ms":
            RenderingServer.viewport_get_measured_render_time_gpu(rid),
        "vram_mb": Performance.get_monitor(
            Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
        "texturas_mb": Performance.get_monitor(
            Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
        "scaling_3d": vp.scaling_3d_scale,
        "cap_fps": Engine.max_fps,
        "janela": vp.get_visible_rect().size,
    }


func _process(delta: float) -> void:
    _tempo_ligado += delta
    _acumulado += delta
    if _acumulado >= ATUALIZA_A_CADA:
        _acumulado = 0.0
        # minimo so apos 1 s: o tranco de ligar/carregar nao conta
        if _tempo_ligado > 1.0:
            var fps := float(Engine.get_frames_per_second())
            _fps_min = fps if _fps_min < 0.0 else minf(_fps_min, fps)
        _atualizar()


## 116312 -> "116.312" (leitura rapida no notebook).
func _mil(n: int) -> String:
    var s := str(absi(n))
    var r := ""
    while s.length() > 3:
        r = "." + s.right(3) + r
        s = s.left(s.length() - 3)
    return ("-" if n < 0 else "") + s + r


func _atualizar() -> void:
    var m := medidas()
    var janela: Vector2 = m["janela"]
    _rotulo.text = "PERFORMANCE — %s  (F3 esconde)\n" % m["lugar"] \
        + "FPS %d (min %s)   frame %.1f ms   cap %s\n" % [
            m["fps"],
            str(int(m["fps_min"])) if float(m["fps_min"]) >= 0.0
                else "…",
            m["frame_ms"],
            str(m["cap_fps"]) if int(m["cap_fps"]) > 0 else "livre"] \
        + "draw calls %d   tris/primitivas %s   objetos %s\n" % [
            m["draw_calls"], _mil(int(m["primitivas"])),
            _mil(int(m["objetos"]))] \
        + "CPU processo %.2f ms   fisica %.2f ms\n" % [
            m["cpu_processo_ms"], m["cpu_fisica_ms"]] \
        + "render CPU %.2f ms   GPU %.2f ms\n" % [
            m["cpu_render_ms"], m["gpu_render_ms"]] \
        + "VRAM %.1f MB (texturas %.1f MB)   scaling 3D %.2f\n" % [
            m["vram_mb"], m["texturas_mb"], m["scaling_3d"]] \
        + "janela %dx%d   (religar o F3 zera o FPS min)" % [
            int(janela.x), int(janela.y)]


## Amostra a cena ja encenada por `segundos` apos `aquecimento` e
## imprime a linha MEDICAO_F1. Usado por --medir=sala/cozinha/menu.
func medir(cena: String, aquecimento := 2.0,
        segundos := 5.0) -> Dictionary:
    definir_visivel(true)
    await get_tree().create_timer(aquecimento).timeout
    var amostras: Array = []
    var fim := Time.get_ticks_msec() + int(segundos * 1000.0)
    while Time.get_ticks_msec() < fim:
        await get_tree().process_frame
        amostras.append(medidas())
    var n := maxi(1, amostras.size())
    var soma := {}
    var fps_min := 1e9
    var draw_max := 0
    for a in amostras:
        for chave in ["fps", "draw_calls", "primitivas", "objetos",
                "cpu_processo_ms", "cpu_fisica_ms", "cpu_render_ms",
                "gpu_render_ms", "vram_mb", "texturas_mb"]:
            soma[chave] = float(soma.get(chave, 0.0)) + float(a[chave])
        fps_min = minf(fps_min, float(a["fps"]))
        draw_max = maxi(draw_max, int(a["draw_calls"]))
    var r := {"cena": cena, "lugar": lugar_atual(),
        "amostras": amostras.size(),
        "fps_min": fps_min, "draw_calls_max": draw_max,
        "scaling_3d": get_viewport().scaling_3d_scale,
        "cap_fps": Engine.max_fps,
        "janela": get_viewport().get_visible_rect().size}
    for chave in soma:
        r[chave + "_medio"] = float(soma[chave]) / float(n)
    print("MEDICAO_F1 ", JSON.stringify(r))
    return r
