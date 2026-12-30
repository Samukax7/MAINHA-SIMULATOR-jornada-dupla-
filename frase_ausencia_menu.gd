extends RefCounted
## Lista 4 T6.4 — "mainha nao esta mais aqui":
## apresentacao no menu/save depois de final ruim
## (IDEIA DEFINIDA do Lukas, T0.4/T4.3/T5.5). Camada de
## APRESENTACAO pura: dado o leitura_menu() de
## saida_final2.gd (que cobre Final 1 E Final 2 — o
## leitura_menu do saida_final1.gd sozinho NAO conhece
## "encerrada_final_2"), produz o estado do menu
## pos-final. Nao le nem grava arquivo, nao toca audio,
## nao muda fundo/titulo/botoes: quem grava/apaga e o
## saida_final1/saida_final2, quem monta o menu e o
## menu.gd. Modulo nao fiado em nada nesta fatia —
## inerte ate o supervisor plugar (linhas exatas no
## RELATORIO da T6.4); desplugar devolve o menu de hoje
## byte a byte (reversivel).
##
## ESTADO POS-FINAL (Final 1 ou Final 2, frase igual):
## frase exata no lugar do CONTINUAR, sem CONTINUAR,
## JOGAR = novo jogo que exige confirmacao explicita
## antes de preparar_novo_jogo() zerar a tentativa
## (T0.4). Sem "Game Over", sem estatistica de derrota,
## sem consolo, sem texto extra, sem dizer qual final
## foi nem a origem (final/origem ficam so nos campos
## *_interno, para o supervisor; nunca em texto visivel).
##
## MENU FOFO IGUAL POR PADRAO (T6.5 e PONTO EM ABERTO):
## musica, fundo, titulo, OPCOES/SAIR/qualidade/efeitos
## e a dica continuam exatamente como hoje, nos dois
## modos. Nao ha tela propria antes do menu nem mudanca
## de musica/visual aqui — isso e A/B do Lukas no T6.5.
## As unicas diferencas pos-final sao a frase e a
## ausencia do CONTINUAR (e o JOGAR confirmado).
##
## FAIL-CLOSED: leitura invalida, registro corrompido ou
## frase divergente nunca ressuscitam CONTINUAR nem
## mostram texto errado — sem frase (ou com a frase
## exata forcada), sem CONTINUAR, JOGAR confirmado.
## Sem final (save vivo, sem save, outra build ja
## descartada pelo leitura_menu, Final 3 que nao
## encerra): estado normal = menu de hoje, CONTINUAR
## se o leitura_menu disser que pode, JOGAR sem
## confirmacao extra (comportamento atual do menu.gd:
## campanha nova sem apagar save da build atual).
##
## CONTRATO P/ SUPERVISOR (menu.gd; linhas exatas e
## funcoes no RELATORIO da T6.4):
##   const SaidaFinal2Script := preload(
##       "res://saida_final2.gd")  # cobre Final 1 e 2
##   const FraseAusenciaMenu := preload(
##       "res://frase_ausencia_menu.gd")
##   var estado := FraseAusenciaMenu.estado_menu(
##       _saida_final2.leitura_menu())
##   # em _montar_botoes, no lugar do bloco CONTINUAR:
##   if estado["mostrar_frase"]:
##       FraseAusenciaMenu.inserir_frase(_botoes, estado)
##   elif estado["mostrar_continuar"]:
##       ... bloco CONTINUAR de hoje, sem mudanca ...
##   # em _jogar(false), antes de entrar:
##   if estado["jogar_requer_confirmacao_explicita"]:
##       var conf := FraseAusenciaMenu \
##           .confirmar_novo_jogo(estado, true)
##       if not conf["autorizado"] or not _saida_final2 \
##               .preparar_novo_jogo(
##                   conf["ctx_preparar_novo_jogo"]):
##           return  # nao entra, nao ressuscita

## Frase exata (T6.4): minusculas, sem ponto final, sem
## Game Over/estatistica/consolo acrescentados. Mesma
## constante de saida_final1.gd/saida_final2.gd.
const FRASE_AUSENCIA := "mainha não está mais aqui"
## Texto do botao JOGAR de hoje (menu.gd _montar_botoes):
## nao muda no pos-final — quem mudou foi o jogador.
const TEXTO_JOGAR := "▶  JOGAR"
const MODO_NORMAL := "normal"
const MODO_POS_FINAL := "pos_final"
const MODO_CORROMPIDO := "registro_corrompido"
const MODO_INVALIDO := "leitura_invalida"


## Estado de apresentacao do menu a partir do
## leitura_menu() do saida_final2.gd. Puro e
## deterministico: mesmo leitura, mesmo estado; sem
## IO, sem RNG, sem relogio. ctx reservado (nenhuma
## chave muda o estado nesta fatia — T6.5 em aberto).
static func estado_menu(leitura: Variant,
        _ctx: Dictionary = {}) -> Dictionary:
    if not (leitura is Dictionary) \
            or not (leitura as Dictionary).has("mostrar_frase") \
            or not (leitura as Dictionary).has("pode_continuar"):
        return _estado(MODO_INVALIDO, false, false, "",
            true, "", "", "leitura_menu_invalida")
    var dados: Dictionary = leitura
    var motivo := String(dados.get("motivo", ""))
    # frase manda: se o registro diz encerrada, nao ha
    # CONTINUAR nem que o leitura traga pode_continuar
    # true por engano, e o texto e sempre o exato (frase
    # divergente/adulterada nunca vai pra tela).
    if bool(dados.get("mostrar_frase", false)):
        return _estado(MODO_POS_FINAL, true, false, "",
            true, String(dados.get("final", "")),
            String(dados.get("origem", "")), motivo)
    # registro corrompido (saida_final2 fail-closed):
    # sem frase inventada, sem CONTINUAR, novo jogo
    # confirmado limpa a tentativa (T0.4).
    if motivo == "registro_de_ausencia_corrompido":
        return _estado(MODO_CORROMPIDO, false, false, "",
            true, "", "", motivo)
    # sem final: menu de hoje. Outra build ja foi
    # descartada dentro do leitura_menu (sem frase, sem
    # CONTINUAR); Final 3 nao passa por aqui e continua
    # no mesmo save, sem frase.
    var pode := bool(dados.get("pode_continuar", false))
    return _estado(MODO_NORMAL, false, pode,
        String(dados.get("slot_continuar", "")) if pode
            else "",
        false, "", "", motivo)


static func _estado(modo: String, mostrar_frase: bool,
        mostrar_continuar: bool, slot: String,
        jogar_confirmado: bool, final_interno: String,
        origem_interna: String, motivo: String) -> Dictionary:
    return {
        "modo": modo,
        # frase: unico texto novo visivel, e so pos-final
        "mostrar_frase": mostrar_frase,
        "frase": FRASE_AUSENCIA if mostrar_frase else "",
        "textos_visiveis_novos":
            [FRASE_AUSENCIA] if mostrar_frase else [],
        "texto_extra": "",
        # CONTINUAR: ausente pos-final/corrompido/invalido
        "mostrar_continuar": mostrar_continuar,
        "slot_continuar": slot,
        # JOGAR: sempre visivel, mesmo texto; pos-final e
        # novo jogo confirmado, normal e o de hoje
        "jogar_visivel": true,
        "jogar_texto": TEXTO_JOGAR,
        "jogar_acao": "novo_jogo_confirmado"
            if jogar_confirmado else "novo_jogo",
        "jogar_requer_confirmacao_explicita":
            jogar_confirmado,
        # resto do menu fofo igual (T6.5 em aberto: nao
        # muda musica/visual, sem tela propria)
        "opcoes_visivel": true,
        "sair_visivel": true,
        "menu_fofo_igual": true,
        "alterar_musica": false,
        "alterar_visual": false,
        "tela_propria_antes_do_menu": false,
        # proibicoes T6.4
        "game_over_exibido": false,
        "estatistica_exibida": false,
        "consolo_exibido": false,
        "tentativa_encerrada": modo == MODO_POS_FINAL,
        # so p/ supervisor/log: NUNCA exibir (a frase e a
        # mesma nos dois finais; origem nao se anuncia)
        "final_interno": final_interno,
        "origem_interna": origem_interna,
        "motivo": motivo,
    }


## Porta do JOGAR pos-final: so autoriza zerar a
## tentativa com confirmacao explicita do jogador (o
## gesto de apertar JOGAR vendo a frase, ou um dialogo
## se o Lukas pedir no T6.5 — texto de dialogo nao e
## inventado aqui). Devolve o ctx pronto p/
## saida_final2.preparar_novo_jogo(). No modo normal
## nao ha o que confirmar: autorizado sem ctx (JOGAR
## de hoje nao apaga save nem registro).
static func confirmar_novo_jogo(estado: Dictionary,
        confirmacao_explicita: bool) -> Dictionary:
    if not bool(estado.get(
            "jogar_requer_confirmacao_explicita", false)):
        return {"autorizado": true,
            "ctx_preparar_novo_jogo": {},
            "motivo": ""}
    if not confirmacao_explicita:
        return {"autorizado": false,
            "ctx_preparar_novo_jogo": {},
            "motivo": "sem_confirmacao_explicita"}
    return {"autorizado": true,
        "ctx_preparar_novo_jogo":
            {"confirmacao_explicita": true},
        "motivo": ""}


## Rotulo da frase, no lugar do CONTINUAR. Estilo
## espelhado da dica que o menu ja mostra (branco com
## sombra sobre a foto, centrado), fonte 24 como o
## botao CONTINUAR que ele substitui e mesma altura
## minima dele (46) p/ a coluna nao pular. Sem fundo,
## sem borda, sem icone: apresentacao visual final e
## aprovacao/A/B do Lukas (T6.4/T6.5). Nao rouba foco
## nem clique (mouse_filter ignore): foco inicial
## continua no JOGAR, como hoje. null se nao mostrar.
static func criar_rotulo_frase(estado: Dictionary) -> Label:
    if not bool(estado.get("mostrar_frase", false)):
        return null
    var rotulo := Label.new()
    rotulo.name = "FraseAusencia"
    rotulo.text = FRASE_AUSENCIA
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    rotulo.custom_minimum_size = Vector2(320, 46)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.add_theme_font_size_override("font_size", 24)
    rotulo.add_theme_color_override("font_color",
        Color(1, 1, 1, 0.92))
    rotulo.add_theme_color_override("font_shadow_color",
        Color(0.25, 0.12, 0.10, 0.8))
    rotulo.add_theme_constant_override("shadow_offset_x", 2)
    rotulo.add_theme_constant_override("shadow_offset_y", 2)
    return rotulo


## Insere a frase na caixa de botoes do menu (VBox
## _botoes), centrada como o CONTINUAR de hoje
## (CenterContainer). Chamado no ponto do bloco
## CONTINUAR em _montar_botoes (so JOGAR na caixa),
## posicao -1 ja cai entre JOGAR e OPCOES. Devolve o
## rotulo, ou null sem frase (caixa intocada).
static func inserir_frase(caixa: Container,
        estado: Dictionary, posicao: int = -1) -> Label:
    var rotulo := criar_rotulo_frase(estado)
    if rotulo == null or caixa == null:
        return null
    var centro := CenterContainer.new()
    centro.name = "FraseAusenciaCentro"
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    centro.add_child(rotulo)
    caixa.add_child(centro)
    if posicao >= 0 and posicao < caixa.get_child_count():
        caixa.move_child(centro, posicao)
    return rotulo


## Reversivel: tira a frase (e o centro dela) da caixa,
## sem tocar em nenhum outro botao. Quem chama decide
## quando (ex.: depois do novo jogo confirmado, se o
## menu remontar na mesma cena).
static func remover_frase(rotulo: Label) -> void:
    if rotulo == null or not is_instance_valid(rotulo):
        return
    var pai := rotulo.get_parent()
    if pai != null and pai.name == "FraseAusenciaCentro":
        pai.queue_free()
    else:
        rotulo.queue_free()
