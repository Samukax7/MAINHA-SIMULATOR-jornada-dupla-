extends RefCounted
## N21 (2026-12-30): intensidade da lente de estresse/glitch
## nas Opcoes -- 100% / 50% / desligado, persistente em
## user://acessibilidade.cfg. Desligar a lente nao apaga
## sinal narrativo nenhum (fala/revelacao moram fora dela);
## so o efeito visual some. Quem aplica e a logica ao criar
## a lente e a pausa ao trocar no meio do jogo.

const ARQUIVO := "user://acessibilidade.cfg"
const VALORES := [1.0, 0.5, 0.0]

# teste aponta p/ arquivo temporario sem sujar a preferencia
static var arquivo_prefs := ARQUIVO


static func intensidade_lente() -> float:
    var cfg := ConfigFile.new()
    cfg.load(arquivo_prefs)
    var v := float(cfg.get_value(
        "acessibilidade", "intensidade_lente", 1.0))
    # so os tres degraus das Opcoes; valor estranho = 100%
    for degrau in VALORES:
        if absf(v - degrau) < 0.01:
            return degrau
    return 1.0


static func definir_intensidade_lente(v: float) -> void:
    var cfg := ConfigFile.new()
    cfg.load(arquivo_prefs)
    cfg.set_value("acessibilidade", "intensidade_lente",
        clampf(v, 0.0, 1.0))
    cfg.save(arquivo_prefs)


static func rotulo(v: float) -> String:
    if v >= 0.99:
        return "100%"
    if v <= 0.01:
        return "Desligado"
    return "50%"
