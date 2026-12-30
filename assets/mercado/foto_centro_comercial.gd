extends SceneTree
## Foto de prova do centro comercial (Lista 6 C1) com assets
## reais (fachada do mercado + taxi + centro), sem passar pelo
## jogo: vistas que o --screenshot do jogo nao alcanca (lado
## oeste e panorama da rua inteira).
##   xvfb-run godot --path . --resolution 1280x720 -s \
##     res://assets/mercado/foto_centro_comercial.gd -- \
##     --vista=panorama|oeste|leste --hora=9.5|21.5 \
##     --saida=/caminho/foto.png

const CentroComercial := preload(
    "res://assets/mercado/centro_comercial.gd")


func _init() -> void:
    var vista := "panorama"
    var hora := 9.5
    var saida := "user://screenshots/centro_panorama.png"
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--vista="):
            vista = a.trim_prefix("--vista=")
        elif a.begins_with("--hora="):
            hora = float(a.trim_prefix("--hora="))
        elif a.begins_with("--saida="):
            saida = a.trim_prefix("--saida=")
    var noite := hora < 5.5 or hora >= 19.6
    var cena := Node3D.new()
    root.add_child(cena)
    var ambiente := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.05, 0.10, 0.28) if noite \
        else Color(0.55, 0.68, 0.85)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.35, 0.42, 0.62) if noite \
        else Color(0.95, 0.95, 0.92)
    env.ambient_light_energy = 0.55 if noite else 0.85
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    ambiente.environment = env
    cena.add_child(ambiente)
    var sol := DirectionalLight3D.new()
    sol.rotation_degrees = Vector3(-48, -32, 0)
    sol.light_energy = 0.25 if noite else 1.15
    cena.add_child(sol)
    var fachada: Node3D = load(
        "res://assets/mercado/mercado-fachada.glb") \
        .instantiate()
    cena.add_child(fachada)
    var taxi: Node3D = load("res://assets/mercado/taxi.glb") \
        .instantiate()
    taxi.position = Vector3(4.6, 0, 5.6)
    cena.add_child(taxi)
    var centro = CentroComercial.new()
    cena.add_child(centro)
    centro.setup()
    if noite:
        centro.aplicar_tinta(Color(0.30, 0.37, 0.57), 1.0)
    var camera := Camera3D.new()
    camera.fov = 62.0
    cena.add_child(camera)
    match vista:
        "oeste":
            camera.position = Vector3(-8.0, 2.0, 11.5)
            camera.look_at(Vector3(-16.5, 2.0, 0))
        "pbr":
            camera.position = Vector3(10.5, 1.8, 8.0)
            camera.look_at(Vector3(15.0, 0.2, 1.5))
        "leste":
            camera.position = Vector3(9.0, 2.0, 12.5)
            camera.look_at(Vector3(20.0, 2.0, 0))
        _:
            camera.position = Vector3(2.0, 8.5, 30.0)
            camera.look_at(Vector3(2.0, 1.8, 0))
    camera.current = true
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    DirAccess.make_dir_recursive_absolute(
        ProjectSettings.globalize_path(saida.get_base_dir())
        if saida.begins_with("user://") else saida.get_base_dir())
    var caminho := ProjectSettings.globalize_path(saida) \
        if saida.begins_with("user://") else saida
    print("FOTO_CENTRO ", caminho, " erro=",
        img.save_png(caminho), " vista=", vista,
        " hora=", hora)
    quit()
