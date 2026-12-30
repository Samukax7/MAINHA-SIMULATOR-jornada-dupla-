extends SceneTree
## Checks do Agente A (som + terror, 2026-12-30):
## S1/S2/S5/S6/S7 audio, S3 desenhos, S4 chiado Final1,
## A1/A2/A3 cameras, D2/D4/D5/D6 motor+encenacao.
## Rodar: godot --headless --path . --script
## res://teste_agente_a.gd

var _falhas: Array = []
var _total := 0


func _check(nome: String, ok: bool) -> void:
    _total += 1
    if not ok:
        _falhas.append(nome)
    print("CHECK_A ", nome, " ", "OK" if ok else "FALHOU")


func _init() -> void:
    _rodar.call_deferred()


func _rodar() -> void:
    var AudioMod = load("res://audio.gd")
    var audio = AudioMod.new()
    root.add_child(audio)
    await process_frame
    await process_frame

    # S1/S6 curva de pitch
    _check("s1_pitch_60", AudioMod.pitch_musica_para_estresse(60.0) == 1.0)
    _check("s1_pitch_70", absf(AudioMod.pitch_musica_para_estresse(70.0) - 0.925) < 0.001)
    _check("s6_pitch_80", AudioMod.pitch_musica_para_estresse(80.0) == 0.85)
    _check("s6_pitch_100", AudioMod.pitch_musica_para_estresse(100.0) == 0.62)
    # S5 zumbido: mudo <1, -52 em 1, teto -18 em 100
    _check("s5_zumbido_0", AudioMod.zumbido_db_para_estresse(0.0) == -60.0)
    _check("s5_zumbido_1", AudioMod.zumbido_db_para_estresse(1.0) == -52.0)
    _check("s5_zumbido_teto", AudioMod.zumbido_db_para_estresse(100.0) == -18.0)
    _check("s5_zumbido_meio", AudioMod.zumbido_db_para_estresse(50.0) > -52.0 and AudioMod.zumbido_db_para_estresse(50.0) < -30.0)

    # S2 coracao so de 80% (gate no nivel da logica)
    audio.coracao(0.3)  # ~72% no mapeamento antigo
    _check("s2_coracao_cedo_nao", audio.estado_som_estresse()["coracao_nivel"] == 0.0)
    audio.coracao_estresse(79.0)
    _check("s2_coracao_79_nao", audio.estado_som_estresse()["coracao_nivel"] == 0.0)
    audio.coracao_estresse(90.0)
    _check("s2_coracao_90_sim", audio.estado_som_estresse()["coracao_nivel"] > 0.7)
    audio.coracao(0.0)

    # S7 violino + cooldown
    _check("s7_violino_toca", audio.violino_terror(1.0))
    _check("s7_violino_cooldown", not audio.violino_terror(1.0))
    _check("s7_violino_zero", not audio.violino_terror(0.0))
    # S4 API chiado
    audio.chiado_tv(true, -16.0)
    await process_frame
    _check("s4_chiado_api", audio.estado_som_estresse()["chiado_tocando"])
    audio.chiado_tv(false)

    # S1/S5/S6 ao vivo: musica do jogo + estresse 90
    audio.tocar_musica_jogo()
    await process_frame
    audio.atualizar_estresse_sonoro(90.0)
    for i in 12:
        audio._aplicar_som_estresse(0.25)
    var est: Dictionary = audio.estado_som_estresse()
    _check("s6_reversa_mix", float(est["reversa_mix"]) > 0.9)
    _check("s6_reversa_tocando", bool(est["reversa_tocando"]))
    _check("s6_pitch_ao_vivo", float(est["pitch_musica"]) < 0.8)
    _check("s5_zumbido_tocando", bool(est["zumbido_tocando"]) and float(est["zumbido_db"]) <= -18.0)
    # estresse cai: reversa volta, zumbido some
    audio.atualizar_estresse_sonoro(0.0)
    for i in 16:
        audio._aplicar_som_estresse(0.25)
    est = audio.estado_som_estresse()
    _check("s6_reversa_volta", float(est["reversa_mix"]) == 0.0 and not bool(est["reversa_tocando"]))
    _check("s5_zumbido_para", not bool(est["zumbido_tocando"]))
    _check("s1_pitch_volta", float(est["pitch_musica"]) > 0.95)

    # D: motor aprovados + elegivel sem contador fantasma
    var MotorMod = load("res://motor_inconsistencia.gd")
    var motor = MotorMod.new()
    motor.definir_aprovados(MotorMod.APROVADOS_CAMPANHA)
    var aprov: Array = motor.aprovados_ids()
    _check("d_aprovados", aprov == ["gato_encarando", "som_outro_comodo", "objeto_duplicado", "utensilio_flutua", "porta_nao_fecha"])
    _check("d_recusados_fora", not aprov.has("musica_corta") and not aprov.has("prompt_parede") and not aprov.has("camera_fov_pulsa") and not aprov.has("colo_demora_soltar") and not aprov.has("quarto_sumindo") and not aprov.has("luz_volta_sozinha") and not aprov.has("visita_lugar_errado"))
    var ctx := {"dia": 9, "hora_min": 1140.0, "estresse": 60.0,
        "energia": 50.0, "tempo_ativo_campanha_s": 7200.0,
        "bloqueado": false, "repeticoes": {}}
    _check("d2_elegivel", motor.elegivel_agora(ctx) == "som_outro_comodo")
    var eventos: Array = motor.tick(0.1, ctx)
    _check("d2_dispara", eventos.size() == 1 and eventos[0]["id"] == "som_outro_comodo")
    motor.cancelar("teste")

    # D5/D6 encenacao isolada + sting
    var EncMod = load("res://desconfortos_encenacao.gd")
    var enc = EncMod.new()
    root.add_child(enc)
    await process_frame
    enc.configurar(audio)
    var utensilio := Node3D.new()
    utensilio.position = Vector3(1, 0.462, 1)
    root.add_child(utensilio)
    _check("d5_inicia", enc.iniciar("utensilio_flutua", 3.5, 1.0, {"utensilio": utensilio}))
    enc._avancar_flutua(0.5)
    _check("d5_flutua_1cm", absf(utensilio.position.y - 0.472) < 0.0005)
    enc._avancar_flutua(1.0)
    _check("d5_assenta", absf(utensilio.position.y - 0.462) < 0.0005)
    enc.encerrar("teste")
    _check("d5_restaura", utensilio.position == Vector3(1, 0.462, 1))
    var pivo := Node3D.new()
    root.add_child(pivo)
    _check("d6_inicia", enc.iniciar("porta_nao_fecha", 5.0, 1.0, {"porta_pivo": pivo, "porta_aberto": -1.75}))
    enc._avancar_porta(0.4)
    _check("d6_fresta", absf(pivo.rotation.y + 0.06) < 0.001)
    enc.encerrar("teste")
    _check("d6_fecha", pivo.rotation.y == 0.0)
    _check("d_ids", EncMod.IDS.has("utensilio_flutua") and EncMod.IDS.has("porta_nao_fecha"))

    # A1/A2/A3 + S4 cutscenes
    var cam := Camera3D.new()
    root.add_child(cam)
    var mae := Node3D.new()
    mae.position = Vector3(2, 0, -2)
    root.add_child(mae)
    var F3 = load("res://cutscene_final3_espelho.gd")
    var f3 = F3.criar(root)
    await process_frame
    _check("a1_prioridade_f3", f3.process_priority == 120)
    _check("a2_f3_dispara", f3.disparar({"gatilho_confirmado": true, "dev_forcar": true, "semana": 9, "mae": mae, "camera": cam, "espelho": "banheiro", "posicionar_mae": true}))
    f3.atualizar(0.1)
    _check("a2_camera_dentro_banheiro", cam.global_position.x > 5.5 and cam.global_position.x < 7.5 and cam.global_position.z > -3.2 and cam.global_position.z < 0.0)
    _check("a2_mae_de_frente_espelho", absf(absf(mae.global_rotation.y) - PI) < 0.01)
    _check("a1_camera_current", cam.current)
    f3.cancelar()
    var F1 = load("res://cutscene_final1_colapso.gd")
    var f1 = F1.criar(root)
    await process_frame
    _check("a1_prioridade_f1", f1.process_priority == 120)
    _check("s4_f1_dispara", f1.disparar({"gatilho_confirmado": true, "dev_forcar": true, "mae": mae, "camera": cam}))
    f1.atualizar(2.0)
    var amostra: Dictionary = F1.amostra_em(3.0)
    _check("s4_chiado_amostra", float(amostra["chiado_intensidade"]) > 0.2 and float(amostra["chiado_volume_db"]) <= -16.0)
    _check("s4_chiado_na_tela", bool(f1.estado()["chiado_visivel"]))
    _check("s4_chiado_som", bool(f1.estado()["chiado_tocando"]))
    f1.pular()
    _check("s4_chiado_para_no_fim", not bool(f1.estado()["chiado_tocando"]))
    var F2 = load("res://cutscene_final2_verdade.gd")
    var f2 = F2.criar(root)
    await process_frame
    _check("a1_prioridade_f2", f2.process_priority == 120)

    # S3 desenhos em ordem no mesmo dia
    var TvMod = load("res://tv_danca_desenho.gd")
    var tv = TvMod.new()
    root.add_child(tv)
    tv.set_process(false)  # sem setup/main: so a logica pura
    await process_frame
    tv.aplicar_estado_save({"desenhos": [], "desenhos_dias": []})
    var seq: Array = []
    for estresse in [5.0, 30.0, 60.0, 75.0]:
        var d: Dictionary = tv.decidir_tema_desenho(3, 1, 600.0, estresse)
        if bool(d.get("novo", false)):
            seq.append(int(d["indice"]))
            tv.adicionar_desenho(int(d["indice"]))
            tv.registrar_desenho_colado(int(d["indice"]), true, 3, 1, estresse)
    _check("s3_sequencia", seq == [0, 1, 2] and tv.desenhos() == [0, 1, 2])
    _check("s3_marco_pendente", tv.marco_pendente(55.0) and not tv.marco_pendente(54.0))
    _check("s3_caps", TvMod.cap_novos_dia(30.0) == 2 and TvMod.cap_novos_dia(95.0) == 4)
    _check("s3_marcos", TvMod.marco_estresse_tema(7) == 100.0 and TvMod.marco_estresse_tema(1) == 25.0)

    print("TESTE_AGENTE_A total=", _total, " falhas=", _falhas,
        " ", "OK" if _falhas.is_empty() else "FALHOU")
    quit(0 if _falhas.is_empty() else 1)
