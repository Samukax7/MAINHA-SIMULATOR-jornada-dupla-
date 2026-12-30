extends SceneTree
## Check isolado do centro comercial (Lista 6 C1), sem rodar
## a suite compartilhada:
##   godot --headless --path . -s \
##     res://assets/mercado/teste_centro_comercial.gd
## Imprime TESTE_CENTRO_COMERCIAL {...} OK/FALHOU e sai.

const CentroComercial := preload(
    "res://assets/mercado/centro_comercial.gd")


func _init() -> void:
    var centro = CentroComercial.new()
    root.add_child(centro)
    centro.setup()
    var r: Dictionary = centro.testar()
    centro.aplicar_tinta(Color(0.30, 0.37, 0.57), 1.0)
    centro.definir_ativo(false)
    var desligado_ok: bool = not centro.visible
    centro.definir_ativo(true)
    var ok: bool = int(r.get("fachadas", 0)) == 7 \
        and bool(r.get("dentro_orcamento", false)) \
        and bool(r.get("taxi_sem_clipping", false)) \
        and desligado_ok and centro.visible
    print("TESTE_CENTRO_COMERCIAL ", JSON.stringify(r),
        " ", "OK" if ok else "FALHOU")
    quit(0 if ok else 1)
