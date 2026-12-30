extends RefCounted
## Lista 4 T3.6 (Agente A) — catalogo PURO das texturas de
## destruicao (casa e revelacao). Nao desenha, nao tem cena,
## nao tem save, nao tem HUD: so diz ONDE cada celula mora
## no atlas compartilhado e QUAL faixa um nivel pode usar.
## Quem desenha e T3.5 (casa), T3.7 (utensilios) e T5.6
## (prisao/revelacao), cada um no seu modulo.
##
## Atlas (assets/destruicao/, procedural, seed fixa):
##   atlas_destruicao.png 1024x1024, grade 4x4, celula 256
##     colunas = superficies: parede | piso | movel | porta
##     linhas  = faixas: gasto | sujo | quebrado | maximo
##   atlas_revelacao.png 512x256, 2 celulas 256: mae|crianca
##     variante PROPRIA (tecido gasto/pele cansada, placeholder
##     abstrato sem personagem) — nunca textura de parede no
##     corpo. Arte final e A/B do Lukas na T5.6.
## Uma celula por faixa/superficie; nenhum mapa por objeto.
## Custo: ~145 KB em disco (quantizado), ~6,0 MiB VRAM
## estimada com mipmaps se os dois atlas estiverem residentes
## (casa 5,33 + revelacao 0,67); revelacao so precisa entrar
## na cena do final. Draws: 0 por este modulo — o overlay de
## quem consome segue 1 draw (MultiMesh de T3.5).
##
## Regra do teto (igual T3.5): na rotina comum o nivel
## gradual para em TETO_GRADUAL (0,72) e a faixa maxima
## (prisao 100%) e INALCANCAVEL. Ela so abre com gate final
## explicito: FINAL_APROVADO=true (aprovacao do Lukas, T4/T5)
## E o chamador passando permitir_final=true. Gate DESLIGADO
## por padrao: nada dispara em campanha a partir daqui.
##
## Migracao de T3.5 (supervisor, depois do A/B): o atlas
## atual assets/casa_colapso/atlas_colapso.png (2x2: mancha/
## trinca/porta/cacos) NAO foi alterado. Para adotar este
## conjunto, casa_colapso_gradual.gd troca ATLAS_CAMINHO e o
## mapa CELULAS por celula_uv(superficie, faixa) daqui,
## mantendo instancias/limiares/alfa; mancha antiga ~ parede/
## piso na faixa do nivel, trinca ~ parede quebrado, porta
## torta ~ porta quebrado, cacos ~ piso quebrado. T3.7 usa
## movel/porta; T5.6 usa faixa maximo + atlas_revelacao.
## Reversivel: voltar o caminho restaura o visual T3.5.

const CAMPANHA_APROVADO := true
const FINAL_APROVADO := true
const TETO_GRADUAL := 0.72
const NIVEL_MAXIMO := 1.0

const ATLAS_CASA := "res://assets/destruicao/atlas_destruicao.png"
const ATLAS_REVELACAO := "res://assets/destruicao/atlas_revelacao.png"
const MANIFESTO := "res://assets/destruicao/atlas_destruicao.json"

const SUPERFICIES := ["parede", "piso", "movel", "porta"]
const FAIXAS := ["gasto", "sujo", "quebrado", "maximo"]
const REVELACAO := ["mae", "crianca"]
## Alfa-base sugerido do overlay por faixa (quem desenha
## multiplica pelo seu fade de limiar; faixa 0 = limpo, sem
## celula). Intensidade do desenho ja sobe dentro da celula.
const ALFA_FAIXA := [0.0, 0.55, 0.75, 0.90, 1.00]
## Limiares de nivel por faixa (mesmos cortes de T3.5):
## 1 gasto >=0,16 · 2 sujo >=0,38 · 3 quebrado >=0,58 ·
## 4 maximo so nivel 1,0 com gate final (ver faixa_do_nivel).
const LIMIAR_FAIXA := [0.0, 0.16, 0.38, 0.58, 1.00]

const _COLUNAS := 4
const _LINHAS := 4
const _MARGEM_UV := 0.004  # anti-sangria entre celulas


## Nivel efetivo: rotina clampa no teto gradual; 1,0 so com
## gate final aprovado E pedido explicito do chamador.
static func nivel_efetivo(nivel: float,
        permitir_final: bool = false) -> float:
    var teto := NIVEL_MAXIMO if (FINAL_APROVADO \
        and permitir_final) else TETO_GRADUAL
    return clampf(nivel, 0.0, teto)


## Faixa 0..4 de um nivel. Sem gate final, nunca devolve 4,
## mesmo com nivel 1,0 entrando (defesa em profundidade:
## um chamador errado nao mostra a prisao na rotina).
static func faixa_do_nivel(nivel: float,
        permitir_final: bool = false) -> int:
    var n := nivel_efetivo(nivel, permitir_final)
    if n >= NIVEL_MAXIMO:
        return 4
    if n >= LIMIAR_FAIXA[3]:
        return 3
    if n >= LIMIAR_FAIXA[2]:
        return 2
    if n >= LIMIAR_FAIXA[1]:
        return 1
    return 0


static func alfa_da_faixa(faixa: int) -> float:
    return ALFA_FAIXA[clampi(faixa, 0, 4)]


## Retangulo UV (0..1) da celula superficie x faixa (1..4).
## Faixa 0 (limpo) ou nome invalido: Rect2 vazio — quem
## desenha esconde a instancia, nao amostra celula errada.
static func celula_uv(superficie: String, faixa: int) -> Rect2:
    var coluna := SUPERFICIES.find(superficie)
    if coluna < 0 or faixa < 1 or faixa > 4:
        return Rect2()
    var passo := Vector2(1.0 / _COLUNAS, 1.0 / _LINHAS)
    var origem := Vector2(coluna * passo.x, (faixa - 1) * passo.y)
    return Rect2(origem + Vector2.ONE * _MARGEM_UV,
        passo - Vector2.ONE * _MARGEM_UV * 2.0)


## Celula UV da variante de revelacao ("mae"/"crianca").
## Atlas separado de proposito: nao misturar com a casa.
static func revelacao_uv(quem: String) -> Rect2:
    var coluna := REVELACAO.find(quem)
    if coluna < 0:
        return Rect2()
    var passo := 1.0 / REVELACAO.size()
    return Rect2(Vector2(coluna * passo, 0.0) \
        + Vector2.ONE * _MARGEM_UV,
        Vector2(passo, 1.0) - Vector2.ONE * _MARGEM_UV * 2.0)


## Catalogo completo p/ ferramenta/check: nome -> Rect2 UV.
static func catalogo() -> Dictionary:
    var saida := {}
    for superficie in SUPERFICIES:
        for faixa in range(1, 5):
            saida[superficie + "/" + FAIXAS[faixa - 1]] = \
                celula_uv(superficie, faixa)
    for quem in REVELACAO:
        saida["revelacao/" + quem] = revelacao_uv(quem)
    return saida
