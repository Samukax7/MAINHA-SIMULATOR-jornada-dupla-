extends RefCounted
## N13/N14 (2026-12-30): modo dev EXPLICITO. Build debug
## (APK/Web de teste) NAO libera bastidor sozinha: teclas F
## de A/B, overlay de performance e ajudas [dev] so respondem
## com --dev na linha de comando (ou nas invocacoes de teste
## da suite, que tambem sao explicitas). Jogador sem flag =
## nenhuma tecla de bastidor, em qualquer build.

static func explicito() -> bool:
    for a in OS.get_cmdline_user_args():
        if a == "--dev" or a.begins_with("--teste") \
                or a.begins_with("--validar") \
                or a.begins_with("--screenshot") \
                or a.begins_with("--medir"):
            return true
    return false
