class_name Conversa
extends RefCounted
## API comum de conversa do MAINHA SIMULATOR (2026-12-26).
##
## A mesma animacao "conversa" (Talking__1 do Lukas, aparada e
## em loop) esta embutida na mae, no filho e nos 12 NPCs de
## visita (retarget Mixamo). A logica de dialogo chama:
##
##   Conversa.tocar(personagem)   # mae, filho ou NPC instanciado
##   Conversa.parar(personagem)
##   Conversa.esta_conversando(personagem)
##
## Mae/filho tem API propria (tocar_animacao, com mistura suave
## sobre o idle/walk); NPC de visita e so o GLB instanciado, entao
## aqui o AnimationPlayer dele toca "conversa" em loop e parar
## volta para "idle_visita".

const ANIMACAO := &"conversa"
const IDLE_NPC := &"idle_visita"


static func tocar(personagem: Node) -> bool:
    if personagem == null:
        return false
    if personagem.has_method("tocar_animacao"):
        return bool(personagem.tocar_animacao(ANIMACAO))
    var tocador := _tocador(personagem)
    if tocador == null or not tocador.has_animation(ANIMACAO):
        return false
    tocador.get_animation(ANIMACAO).loop_mode = \
        Animation.LOOP_LINEAR
    tocador.speed_scale = 1.0  # walk da visita anda em outra escala
    tocador.play(ANIMACAO, 0.25)
    return true


static func parar(personagem: Node) -> bool:
    if personagem == null:
        return false
    if personagem.has_method("parar_animacao") \
            and personagem.has_method("animacao_atual"):
        if personagem.animacao_atual() != ANIMACAO:
            return false
        personagem.parar_animacao()
        return true
    var tocador := _tocador(personagem)
    if tocador == null or tocador.current_animation != ANIMACAO:
        return false
    if tocador.has_animation(IDLE_NPC):
        tocador.get_animation(IDLE_NPC).loop_mode = \
            Animation.LOOP_LINEAR
        tocador.speed_scale = 1.0
        tocador.play(IDLE_NPC, 0.25)
    else:
        tocador.stop()
    return true


static func esta_conversando(personagem: Node) -> bool:
    if personagem == null:
        return false
    if personagem.has_method("animacao_atual"):
        return personagem.animacao_atual() == ANIMACAO
    var tocador := _tocador(personagem)
    return tocador != null \
        and tocador.current_animation == ANIMACAO \
        and tocador.is_playing()


static func _tocador(raiz: Node) -> AnimationPlayer:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is AnimationPlayer:
            return no
        pilha.append_array(no.get_children())
    return null
