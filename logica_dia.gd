extends Node
## Fase D da lista aprovada (L1-L8 da Biblia de Logica Inicial):
## relogio do dia de 45 min reais, necessidades da mae/filho/
## gato, tarefas e divida, expectativas, trabalho/dinheiro,
## eventos dirigidos e dia repetivel com leitura.
##
## Decisoes do Lukas respeitadas: filho de 5 anos SEM nome
## (placeholder neutro "o filho"), despesas 500/mes agregadas
## (detalhamento nao decidido), falas placeholder neutras,
## beleza como exigencia social com aperto leve so interno
## (registrado; aperto maior espera o estresse), terror FORA.
##
## Como se joga um dia: PLAY abre 05:30 com ela deitada e o
## filho dormindo ao lado (~06:00 ele acorda). E levanta.
## Celular (C) mostra hora, necessidades, objetivos e saldo.
## T = acao contextual da logica (colo, lavar pratos, arrumar
## divida, gato, atender telefone), Y = chamar o filho,
## B = dar objeto ao filho. PC > Trabalhar abre os cartoes de
## cores/grupos. Deitar a partir das 21:00 fecha o dia com a
## leitura (a noite 19:00-21:30 da Biblia existe); antes disso
## deitar e cochilo. Teto do relogio 23:30: mesmo sem levantar
## da cama o dia fecha. F8 e teclas 1-4/0 sao [dev]: so build
## debug/suite/--dev, documentados na ajuda em jogo (H).
##
## Correcao da Fase D (avaliador, sem liberar a Fase E):
## pausa/leitura modais congelando mundo e input; cobranca
## cumprivel com dedupe e dono no celular; anti-spam com
## cooldown/custo (colo rende ao longo, nao na pegada);
## trabalho 20/tarefa com teto por hora de jogo registrado
## (2/h no expediente, 1/h fora com estresse de hora extra);
## divida com cap/dedupe e comodo real; respiro que nem a
## tecla manual fura; quem liga so se revela ao atender.
##
## Fechamento da Fase D (avaliador nao re-aprovou): nenhuma
## cobranca impossivel -- telefone/entrega/trabalho_telefone/
## visita_ignorada tem prazo de fim de dia (21:30), ligacao/
## visita garantida de manha quando pendentes, atender a
## ligacao do trabalho / a visita resolve, e T oferece acao
## direta de retorno/pagamento pelo celular como caminho
## sempre disponivel. Painel de trabalho/menu PC nao cobre
## a leitura; T/Y/B/F8 nao vazam por inventario/menu PC;
## anti-farm residual (banho teto/dia, cafe decrescente,
## devolucao decrescente + cooldown de colo maior);
## apresentavel/casa_visita com limiar acima do nascimento.
##
## Onda 3 lista 3 (K15+K34+K39, Agente B): gato dorme de
## dia (sonecas sol/sofa/cama no gato_npc, anti-preso de
## porta); lixo enche cozinhando/mercado, sai ate a area
## comum, esquecido cheira e o gato fuca; coisa quebrando
## rotativa (torneira/lampada/chuveiro) conserta com tempo
## ou faz-tudo com dinheiro reusando a visita. Modulo
## gato_lixo_quebra.gd filho desta logica; ganchos aqui:
## setup cria, _comecar_dia/_avancar/organizacao avisam,
## T perto (lixeira/quebra/container) + T na porta (chamar
## faz-tudo), celular/leitura/save leem dele.
##
## Onda 3 lista 3 (K4+K25+K10, Agente A): brinquedos de
## verdade (pega/brinca/larga/pede, divida sobe/desce),
## guardar com ajuda+elogio ensina autonomia, roupa do
## filho suja visivel e troca so no quarto/sujo. Modulo
## brinquedos_roupa.gd na fase_a; ganchos aqui (minimo):
## B entrega brinquedo quando da, elogio avisa o modulo,
## T na divida "brinquedo" guarda os espalhados, cubo
## generico some com brinquedo real na mao dele.
##
## Onda 3 lista 3 (K18+K24+K28+K33, Agente C): ritual
## da noite banho/dentes/historia na cama escolhendo o
## livro por cor (gancho K19 onda 4; preto chama o
## pesadelo K29), pulavel com custo leve e efeito no dia
## seguinte; foto no celular (X, captura reduzida) e
## album na HUD (O, alimenta K38); cesta de roupa suja
## dela/dele no banheiro, variantes acabam se nao lavar.
## Modulo historia_banho_foto_roupa.gd filho desta logica;
## ganchos aqui: setup cria, campanha/dia/fechar avisam,
## T do ritual/cesta antes do colo generico, canal, X/O/Y,
## celular/leitura/save leem dele.
##
## Onda 2 lista 3 (K30+K31+K36, modulo chuva_lista_tempo.gd
## filho desta logica): dia de chuva deterministico muda
## luz/som/sujeira e le na casa inteira (<=48 particulas);
## lista de compras derivada do estoque real aparece no
## celular e marca ✓/☐ no Mercadao; tempo dela (caderno/
## cantar/cha na janela) recupera sem produzir e e o
## primeiro que o dia rouba. Ganchos cirurgicos aqui:
## setup cria o modulo, _comecar_dia avisa/suja a entrada,
## _avancar acelera a sujeira na chuva, T contextual do
## hobby + canal roubavel, celular/leitura/save leem dele.
##
## Onda 2 lista 3 (K21+K22+K29): "nao" (N) so registra com a
## mae na frente do filho e uso demais cobra no comportamento;
## incentivo (P, rosto novo no atlas) elogia/acolhe e ele
## responde; pesadelo ocasional a noite (sorteio ao deitar,
## livro preto K19 aumenta a chance via registrar_livro_preto)
## acorda chamando e colo/incentivo acalmam -- ponte pro terror
## futuro SEM decidir terror: nada sobrenatural acontece.
##
## Onda 1 lista 3 (K37+K35): cafe segura a queda de energia
## por um bloco (2h de jogo, queda a 1/4) e cobra no sono da
## noite (energia de amanha menor; tarde/repetido cobra mais);
## sem cafe o bocejo chega num limiar mais alto (55 x 35).
## Ritual de fechar a casa a partir das 19:00: trancar a porta
## (T junto dela), apagar as luzes, gato dentro, filho na cama
## -- checklist no celular e na leitura, sem tela nova; luz
## acesa ao fechar fica anotada p/ a conta (gancho K32).
##
## K32 lista 3: conta da casa chegando e pagando pelo
## celular. Boleto agregado semanal de 500 (categorias
## nomeadas SEM valor por categoria -- detalhamento segue
## decisao aberta do Lukas): chega dia 4, vence dia 7,
## depois vence 14, 21... (chega 3 dias antes). Luz acesa
## ao fechar soma 5/luz ao ciclo, teto 50, zera ao pagar.
## Atraso: multa unica 50 + juros 5/dia, um boleto por vez
## (atrasado nao empilha), expectativa enquanto nao pagar.
## Pagar so com saldo >= total (nunca saldo negativo por
## aqui, sem game over novo); substitui o desconto mensal
## automatico antigo p/ nao cobrar as despesas duas vezes.
##
## K17 lista 3: soneca da tarde + atencao minima. 13:00 ele
## fica sonolento (rosto), 13:30 vai dormir na cama de casal
## por 75 min de jogo (janela de inicio ate 16:00 se estiver
## no colo/dormindo); demandas pausam e as urgencias quase
## nao sobem -- a mae ganha a tarde. Atencao dada no dia
## (colo/objeto/elogio/chamar/atender, pontos = quanto a
## urgencia baixou) x atencao de menos (urgencia >=65
## sustentada acumula divida) decidem o acordar, sem barra
## nova: calmo (aliviado) ou birra (manhoso, bagunca/sujeira
## onde ele esta, sem punicao dura). Interacao no entorno
## (12:45 ate deitar) vale dobrado; na birra, interagir em
## 15 min de jogo acalma. Visual da soneca e do filho_npc
## (iniciar/encerrar_soneca_tarde, Agente B); sem o metodo,
## cai no ir_dormir/acordar de sempre (guard has_method).
##
## K19 lista 3: armario de livros no escritorio, por cor
## (modulo livros_armario.gd filho desta logica). Y troca a
## cor, T pega/guarda; livro da mao e o da historia K18 e
## dorme na cabeceira; historico le na fita da lombada e a
## influencia e desenho inicial ajustavel (tema do desenho
## K23 + empurraozinho de manha; preto = pesadelo K29 que
## ja existia) — efeito exato de cada genero segue decisao
## do Lukas. Ganchos aqui: setup cria, campanha/dia avisam,
## T do armario depois do ritual e antes do colo, Y, canal,
## celular/save leem dele.
##
## K40 lista 3: a vizinha (visita_f1) pede um favor curto
## (acucar, canal de 4 s, T/Y na conversa) e retribui 2
## dias depois alternando marmita (fome mae/filho) e ficar
## com o filho (atencao/tedio aliviam e pausam 120 min de
## jogo; fome/sono/banheiro seguem). Modulo puro
## favor_vizinha.gd; ganchos aqui: poll na janela 09-17h
## sem empilhar respiro/telefone/escolha/visita/canal,
## fala na conversa, T/Y, canal, demanda/divida de atencao
## pausadas so em atencao/tedio, fechar/comecar dia adia
## sem punir (nunca vira cobranca), save aninhado com .get
## padrao (save antigo migra, VERSAO nao sobe). Sem barra
## de amizade/presente/romance/HUD nova.
##
## T2.5 Lista 4 (Agente A): camada de selecao/fala da
## visita EXTRA de domingo (K8), atras de gate de
## aprovacao DESLIGADO (T25_DOMINGO_APROVADO=false; A/B
## dev no F5, so debug). Gate desligado = campanha
## identica: selecao segue _visita_por_estado() e a fala
## segue FALAS_VISITA, sem consumir _rng a mais.
## Gate ligado: a extra e visita comum (nunca
## profissional) e fala proposta com leitura inocente
## completa -- preocupacao comum com cansaco/casa,
## variando por estado da casa/escalada (K38), sem dizer
## que sabe de algo, sem HUD de pistas, sem punicao nova
## (o aperto beleza/organizacao de sempre nao muda),
## sem final e com a 1a hora de campanha protegida.
## Profissionais e o favor K40 nao passam por aqui.
## Nomes/relacoes/quantidade/falas definitivas e
## hesitar/evitar comodo seguem PONTO EM ABERTO do
## Lukas: nada disso entra sem aprovacao dele (o
## comportamento fisico exigiria visita_evento.gd --
## integracao documentada no relatorio T2.5 agente A).
##
## T3.1 Lista 4: escalada de estresse de campanha
## LIGADA (conclusao Lista 4 2026-12-29; modulo puro
## escalada_estresse.gd; A/B dev no F2 segue p/ debug).
## Faixa interna sobe no
## maximo 1/dia por repeticao (desabamento/sono/casa),
## recuperacao derruba, parcial/alivio congela, 1a hora
## so aviso, domingo carrega sem encerrar; avisos na
## leitura/celular/acordar + corpo existente, sem HUD
## nova. Final 1 dispara pelo caminho critico no
## fechamento (cutscene T4 ligada, arbitragem T0.3).
##
## Numeros iniciais da Biblia 5.2/5.3/9: energia acorda ~70 e
## cai 6/h, fome 8/h, sede 10/h, higiene 4/h, banheiro sobe
## 12/h, cafe +15 (metade com fome < 30), trabalho 20
## dinheiros por tarefa concluida, inicio 2027 com as contas
## do pacote inicial pagas (-500 do primeiro mes).

signal dia_comecou(dia: int)
signal dia_terminou(dia: int, leitura: String)
signal evento_disparado(tipo: String, nivel: String)

# Fases do dia (Biblia 4.2): [inicio_min, fim_min, seg_reais]
# Manha 05:30-08:00 em 11 min reais (3-4 voltas de ronda);
# total 05:30-22:30 = 45 min reais aprovados.
const FASES := [
    [330, 480, 660.0], [480, 720, 480.0], [720, 780, 240.0],
    [780, 1050, 540.0], [1050, 1140, 300.0],
    [1140, 1290, 360.0], [1290, 1350, 120.0]]
const NOMES_FASE := ["Acordar / preparar a criança",
    "Expediente 1", "Almoço", "Expediente 2",
    "Fim de tarde", "Noite", "Depois que todos dormem"]
const SALDO_INICIAL := 2027
const DESPESAS_MES := 500
const PAGAMENTO_TAREFA := 20
const CORES_TRABALHO := [
    ["vermelha", Color(0.90, 0.30, 0.30), 0],
    ["laranja", Color(0.98, 0.55, 0.20), 0],
    ["azul", Color(0.30, 0.55, 0.95), 1],
    ["verde", Color(0.35, 0.78, 0.42), 1],
    ["amarela", Color(0.98, 0.80, 0.25), 2],
    ["roxa", Color(0.62, 0.42, 0.90), 2]]
const GRUPOS_TRABALHO := ["A · quentes (vermelha/laranja)",
    "B · frias (azul/verde)", "C · destaque (amarela/roxa)"]
# N11: fala simples que le definitiva (a definitiva e do
# Lukas quando ele quiser escrever uma a uma)
const FALAS_VISITA := [
    "Oi! Vim te ver um pouco.",
    "Como vocês estão por aqui?",
    "Passei só pra dar um alô.",
    "A casa está com um cheiro bom."]
# T2.5: proposta ajustavel, NAO canon. So liga em
# campanha com aprovacao do Lukas (virar a constante);
# ate la, so o A/B dev (F5) enxerga estas falas.
const T25_DOMINGO_APROVADO := false
const T25_PRIMEIRA_HORA_S := 3600.0  # 1a hora protegida
# limiares = proposta; beleza/organizacao reusam os do
# aperto que ja existe ao atender (legivel, sem cobranca
# nova escondida atras da fala)
const T25_ESTRESSE_CANSACO := 55.0
const T25_ENERGIA_CANSACO := 35.0
const T25_BELEZA_CASA := 40.0
const T25_ORG_CASA := 50.0
const T25_ESCALADA_PREOCUPACAO := 2  # semanas pesando K38
# falas propostas p/ Lukas aprovar/rejeitar/ajustar:
# visita brasileira/comum de domingo, leitura inocente
# completa (cansaco, casa com crianca, oferta de ajuda);
# nenhuma diz/implica que a visita sabe de algo
const T25_FALAS_DOMINGO := {
    "acolhida": [
        "Oi! Domingo sem pressa é o melhor dia "
            + "pra aparecer, né?",
        "Passei pra tomar um café e ver vocês "
            + "um pouquinho.",
        "Queria só dar um abraço em vocês hoje."],
    "cansaco": [
        "Você tá com uma carinha de cansada… "
            + "tá dormindo direito?",
        "Senta um pouco comigo, vai. Domingo "
            + "também é pra descansar.",
        "Tá puxado, né? Dá pra ver. Não precisa "
            + "fazer sala pra mim, não."],
    "casa": [
        "Nem repara, viu? Casa com criança vive "
            + "assim — eu vim ver vocês, não a casa.",
        "Se quiser, eu te ajudo a dar um jeito "
            + "aqui rapidinho, sem cerimônia.",
        "Relaxa com a casa, de verdade. Domingo "
            + "não é dia de faxina pra visita."],
    "preocupacao": [
        "Tô te achando bem cansada essas semanas… "
            + "se precisar de uma mão, me chama, tá?",
        "Você não precisa dar conta de tudo "
            + "sozinha, viu? Me liga quando apertar.",
        "Passa lá em casa um dia desses, só pra "
            + "respirar um pouco. Eu faço um café."]}
const HORA_FECHAR_DEITAR := 1260.0  # 21:00 (Biblia 4.2 noite)
const HORA_TETO_DIA := 1410.0       # 23:30, hora nunca passa
const MAX_DIVIDAS := 12
const TETO_TAREFAS_HORA_EXPEDIENTE := 2  # 20/tarefa POR HORA
const TETO_TAREFAS_HORA_EXTRA := 1
const POS_PIA_COZINHA := Vector3(1.75, 0.0, -4.95)
const POS_PIA_BANHEIRO := Vector3(6.10, 0.0, -0.75)
const POS_BOX := Vector3(6.05, 0.0, -2.65)
const CAFE_SEGURA_MIN := 120.0  # K37: um bloco de 2h de jogo
const HORA_RITUAL := 1140.0     # K35: 19:00, fechar a casa
# K17: soneca da tarde (desenho inicial p/ playtest)
const SONECA_SONOLENTO_MIN := 780.0   # 13:00 le no rosto
const SONECA_INICIO_MIN := 810.0      # 13:30 vai dormir
const SONECA_JANELA_FIM_MIN := 960.0  # 16:00 ultimo inicio
const SONECA_DURACAO_MIN := 75.0      # min de jogo dormindo
const SONECA_ENTORNO_MIN := 765.0     # 12:45 interacao vale 2x
const SONECA_BIRRA_JANELA_MIN := 15.0 # acalmar depois de acordar
const ATENCAO_DIVIDA_LIMIAR := 65.0   # degrau 2 sustentado
const ATENCAO_DIVIDA_TAXA := 20.0     # pontos/h no teto (100)
# K32: conta da casa (boleto agregado, sem valor/categoria)
const CONTA_BASE := 500
const CONTA_CATEGORIAS := "água, luz, internet, comida, " \
    + "reparos, segurança, beleza e produtos infantis"
const CONTA_PRIMEIRA_CHEGADA := 4
const CONTA_PRIMEIRO_VENCIMENTO := 7
const CONTA_CICLO_DIAS := 7
const CONTA_ANTECEDENCIA_DIAS := 3
const CONTA_LUZ_POR_LUZ := 5
const CONTA_LUZ_TETO := 50
const CONTA_MULTA := 50
const CONTA_JUROS_DIA := 5
const POS_PORTA_ENTRADA := Vector3(0.04, 0.0, -1.05)
const ChuvaListaTempo := preload(
    "res://chuva_lista_tempo.gd")  # onda 2 K30/K31/K36
const GatoLixoQuebra := preload(
    "res://gato_lixo_quebra.gd")  # onda 3 K34/K39
const HistoriaBanhoFotoRoupa := preload(
    "res://historia_banho_foto_roupa.gd")  # K18/K24/K28/K33
const LivrosArmario := preload(
    "res://livros_armario.gd")  # K19 armario por cor
const BanheiroRotina := preload(
    "res://banheiro_rotina.gd")  # Lista 7 banheiro
const PoseBracos := preload(
    "res://pose_bracos.gd")  # COLO_DISTANCIA/ALTURA do colo
const FavorVizinha := preload(
    "res://favor_vizinha.gd")  # K40 favor que volta
const SemanaRotina := preload(
    "res://semana_rotina.gd")  # K8 rotina semanal
const DomingoConclusaoMod := preload(
    "res://domingo_conclusao.gd")  # K38 conclusao domingo
const TrabalhoUrgenteMod := preload(
    "res://trabalho_urgente.gd")  # K16 urgente no PC
const MotorInconsistenciaMod := preload(
    "res://motor_inconsistencia.gd")  # T1.2 Lista 4
const DesconfortosEncenacaoMod := preload(
    "res://desconfortos_encenacao.gd")  # itens 2-4 T1.1
const LenteEstresseMod := preload(
    "res://lente_estresse.gd")  # T1.4 Lista 4
const PrefsAcessibilidade := preload(
    "res://preferencias_acessibilidade.gd")  # N21
const EscaladaEstresseMod := preload(
    "res://escalada_estresse.gd")  # T3.1 Lista 4
const EscaladaFinanceiraMod := preload(
    "res://escalada_financeira.gd")  # T3.2 Lista 4
const EscaladaTrabalhoMod := preload(
    "res://escalada_trabalho.gd")  # T3.3 Lista 4
const CasaTermometroMod := preload(
    "res://casa_termometro.gd")  # T3.4 Lista 4
const CasaColapsoMod := preload(
    "res://casa_colapso_gradual.gd")  # T3.5 Lista 4
const PragasCasaMod := preload(
    "res://pragas_casa.gd")  # T3.8 Lista 4
const AliviosEstresseMod := preload(
    "res://alivios_estresse.gd")  # T3.9 Lista 4
const UtensiliosDestruicaoMod := preload(
    "res://utensilios_destruicao.gd")  # T3.7 Lista 4
const CasaDestruidaFinal1Mod := preload(
    "res://casa_destruida_final1.gd")  # T4.1 Lista 4
const CutsceneFinal1Mod := preload(
    "res://cutscene_final1_colapso.gd")  # T4.2 Lista 4
const SaidaFinal1Mod := preload(
    "res://saida_final1.gd")  # T4.3 Lista 4
const CutsceneFinal2Mod := preload(
    "res://cutscene_final2_verdade.gd")  # T5.0 Lista 4
const PoliciaisFinal2Mod := preload(
    "res://policiais_final2.gd")  # T5.1 Lista 4
const NegacaoMaeMod := preload(
    "res://negacao_mae.gd")  # T5.2 Lista 4
const ViradaSalaFinal2Mod := preload(
    "res://virada_sala_final2.gd")  # T5.3 Lista 4
const FolhaJornalFinal2Mod := preload(
    "res://folha_jornal_final2.gd")  # T5.4 Lista 4
const SaidaFinal2Mod := preload(
    "res://saida_final2.gd")  # T5.5 Lista 4
const RevelacaoPrisao100Mod := preload(
    "res://revelacao_prisao100.gd")  # T5.6 Lista 4
const Final3DomingoMod := preload(
    "res://final3_domingo.gd")  # T6.1 Lista 4
const CutsceneFinal3Mod := preload(
    "res://cutscene_final3_espelho.gd")  # T6.2
const CutscenePracinhaMod := preload(
    "res://cutscene_pracinha_sabado.gd")  # T2.8
const MemoriaFinaisMod := preload(
    "res://memoria_finais.gd")  # T6.6 Lista 4
const SegundaVoltaMod := preload(
    "res://segunda_volta.gd")  # T6.7 Lista 4
const SemanasSeguintesMod := preload(
    "res://semanas_seguintes.gd")  # T6.3 Lista 4
const TelaComandosScript := preload(
    "res://tela_comandos.gd")  # N05: dispositivo do celular

var ativo := false
var dia := 1
var hora_min := 330.0
var estado := ""  # abertura / dia / leitura
var mae := {}
var filho_nec := {}
var gato_nec := {}
var saldo := SALDO_INICIAL
var expectativas: Array = []
var dividas: Array = []
var feito_dia: Array = []
var cobrancas_amanha: Array = []
var momento_bom := ""
var tarefas_dia := 0
var descanso_real := 0.0

var _main
var _jogador
var _filho
var _gato
var _rng := RandomNumberGenerator.new()
var _tempo_real := 0.0
var _cafe_timer := 0.0
var _preparando_t := 0.0
var _prev := {}
var _expressao_mae_chave := ""
var _filho_expressao_chave := ""
var _filho_rindo_t := 0.0
var _objeto_filho_t := 0.0
var _objeto_no: MeshInstance3D
var _colo := false
var _colo_t := 0.0
var _colo_limite := 25.0
var _canal := {}
var _prompt_logica: Label
var _leitura_painel: PanelContainer
var _leitura_texto: Label
var _leitura_atual := ""
var _desabou := false
var _sol_original := {}
var _ambiente_original := {}
var _sensibilidade_base := 0.0022
var _divida_raiz: Node3D
var _gato_extras: Node3D
var _agua_gato_no: MeshInstance3D
var _caixa_gato_no: MeshInstance3D
var _divida_seq := 0
# trabalho
var _trabalho_painel: PanelContainer
var _trabalho_info: Label
var _cartoes_ui: Array = []
var _cartao_sel := -1
var _retomada_t := 0.0
var _bloco_interrompido := false
var _trabalhando_antes := false
# eventos
var _evento_timer := 90.0
var _respiro_t := 0.0
var _telefone := {}
var _escolha := {}
var _visita_estado_ant := ""
# K40: favor da vizinha que volta (modulo puro) + flag de
# que a visita ativa e a dela (visita_f1 generica/cobranca
# nao se confunde; fechar dia nao pune a vizinha)
var favor_vizinha = FavorVizinha.new()
var _favor_visita_ativa := false
# K8: calendario derivado do dia salvo (dia 1 = segunda);
# estado so guarda disparo do convite/visita extra
var semana_rotina = SemanaRotina.new()
# T2.5: a visita ativa e a extra de domingo (so o
# _poll_semana marca; limpa quando ela sai/ao virar o
# dia; fora do save -- visita na porta nao salva).
# _t25_domingo_ab_dev e o A/B dev (F5), fora do save.
var _visita_extra_domingo_ativa := false
var _t25_domingo_ab_dev := false
# K38: conclusao da semana no domingo (modulo puro; sem
# nota/trofeu/final por data, avisos carregam se pesou)
var domingo_conclusao = DomingoConclusaoMod.new()
# K16: urgencia aceita roda no PC no lugar dos cartoes;
# estado ""|ligando|escolha|aceita|aberta|feita
var _urgente: Control
var _urgente_estado := ""
var _urgente_dia := 0
var _urgente_modulo_estado := {}
var _urgente_pausado_filho := false
# T1.2 (Lista 4): motor de inconsistencia rara. So o
# gato encarando e aprovado p/ campanha (conclusao
# Lista 4); os outros 11 seguem aguardando aprovacao
# um a um do Lukas e nao disparam. Tempo
# ativo de campanha acumula aqui (abertura/dia, sem
# pausa/leitura), persiste no save e zera em campanha
# nova -- e a trava da 1a hora real do catalogo T1.1.
var motor_inconsistencia = MotorInconsistenciaMod.new()
var _tempo_ativo_campanha_s := 0.0
var _inconsistencia_acum_s := 0.0
var _inconsistencia_teste := false
var _inconsistencia_ultimo_evento := {}
# T1.3: contador de repeticao do gato encarando (fora do
# save; load no meio do dia recomeca = so atrasa, seguro)
var _passagens_comodo := {}
var _comodo_anterior := ""
# Desconfortos 2-4 encenados p/ A/B (aprovado=false no
# motor: campanha nao dispara; so F7/forcar_para_teste).
# _f7_indice gira gato -> som -> musica -> objeto.
var _desconfortos
var _f7_indice := 0
# T1.4: lente de estresse (vinheta/glitch/cinza), layer 2
# sob prompt/HUD; oculta e custo zero abaixo de 55
var _lente_estresse
# T3.1: escalada de estresse de campanha (modulo puro,
# gate LIGADO (conclusao Lista 4) + A/B dev F2;
# irreversivel arma o Final 1 no fechamento, cena T4). Avisos so
# nos canais existentes: leitura do dia, celular, acordar
# e o corpo que ja le o estresse vivo. _t31_ab_dev fora
# do save; faixa/historico salvam como chave opcional v1.
var escalada_estresse = EscaladaEstresseMod.new()
var _t31_ab_dev := false
# T3.2/T3.3: escaladas financeira e de trabalho (modulos
# puros, gates LIGADOS (conclusao Lista 4) + A/B dev F2;
# irreversivel arma o Final 2 no fechamento, cena T5). Avisos nos canais existentes.
var escalada_financeira = EscaladaFinanceiraMod.new()
var escalada_trabalho = EscaladaTrabalhoMod.new()
var _t32_t33_ab_dev := false
# T3.4/T3.5: casa termometro + colapso gradual (gates
# LIGADOS, conclusao Lista 4; gradual nunca 100% na
# rotina -- 100% e so dos finais T4/T5)
var casa_termometro = CasaTermometroMod.new()
var _casa_colapso
var _t34_t35_ab_dev := false
var _colapso_acum_s := 0.0
# T3.8/T3.9: pragas + alivios (gates LIGADOS, conclusao
# Lista 4; pragas so com sujeira, alivio registra nos
# canais existentes e compra tempo sem derrubar faixa)
var _pragas
var alivios_estresse = AliviosEstresseMod.new()
var _t38_t39_ab_dev := false
var _pragas_acum_s := 0.0
# T4.1/T4.2: casa destruida + cutscene Final 1 (gates
# LIGADOS, conclusao Lista 4; aplica so com gatilho
# confirmado no fechamento/T4.3)
var _casa_destruida_final1
var _cutscene_final1
var _t41_t42_ab_dev := false
# T4.3/T5.0: saida Final 1 + cutscene Final 2 (gates
# LIGADOS, conclusao Lista 4; gravam/disparam no final)
var _saida_final1
var _cutscene_final2
# T5.1/T5.2: policiais + negacao (gates LIGADOS,
# conclusao Lista 4; encenam no Final 2)
var _policiais_final2
var _negacao_mae
# T5.3/T5.4: virada p/ sala + folha de jornal (gates
# LIGADOS, conclusao Lista 4; manchete segue em aberto)
var _virada_sala_final2
var _folha_jornal_final2
# Conclusao Lista 4 (2026-12-29, Lukas dormindo):
# gates definidos ligados; possibilidades nao
# aprovadas uma a uma (visitas T2.5, sons T2.6,
# gato sensor T2.3, desconfortos alem do gato)
# seguem inertes documentadas na lista.
var _saida_final2
var _revelacao_prisao100
var _cutscene_final3
var _cutscene_pracinha
var final3_domingo = Final3DomingoMod.new()
var memoria_finais = MemoriaFinaisMod.new()
var segunda_volta = SegundaVoltaMod.new()
var semanas_seguintes = SemanasSeguintesMod.new()
var _final_pronto := {}  # arbitragem T0.3 no fechamento
var _final_rodando := false
var _final3_semana_encenada := 0
var _pracinha_cena_dia := 0
var _utensilios_destruicao
var _utensilios_acum_s := 0.0
# Trava de cutscene (pracinha/finais): input/camera da
# mae congelados, relogio do dia parado, atores dos
# finais em PROCESS_MODE_ALWAYS p/ animacao nao
# congelar com a arvore pausada pela leitura.
var _cutscene_travada := ""
var _process_modes_antes := {}
var _desenho_100_dia := 0  # sol fechou a 100% neste dia
var _renda_garantida_dia := 0  # T3.2: entrega garantida
var _estresse_acordar_dia := 10.0
var _gato_bancada_vezes := 0
var _gato_bancada_dentro := false
var _ultimo_aviso_demanda := -1
var forcar_derramar_cafe := false  # teste
# correcao Fase D: cooldowns anti-spam (tempo real de jogo)
var _cooldowns := {}
var _celular_t := 99.0
var _celular_assinatura := ""
var _estresse_critico_min := 0.0
var _energia_amanha_delta := 0.0
var _cobranca_saldo_ativa := false
var _trabalho_hora := {}  # hora de jogo -> tarefas pagas
var _aberturas_trabalho_dia := 0
var _cafe_seq_vista := 0
var _cafe_dia := 0
var _devolucoes_dia := 0
var _cobranca_disparada_dia := {}
var _chuveiro_alivio := 0.0
var _banho_descanso_dia := 0.0
var _filho_dorme_ate_min := 360.0
# K37 cafe que cobra depois / K35 ritual de fechar a casa
var _cafe_segura_ate_min := -1.0
var _cafe_ultimo_min := -1.0
var _bocejos_dia := 0
var _proximo_bocejo_min := 0.0
var _bocejo_t := 0.0
var _porta_trancada := false
var _luzes_acesas_ao_fechar := 0  # gancho K32 (conta)
var _ritual_ultimo := {}
# K32: um boleto por vez; ativa = dia >= chegada (sem flag
# separada p/ dessincronizar do save). Avisos guardam o
# vencimento/dia ja avisado p/ nao repetir (sem spam).
var _conta_chegada_dia := CONTA_PRIMEIRA_CHEGADA
var _conta_vencimento_dia := CONTA_PRIMEIRO_VENCIMENTO
var _conta_luz_acumulada := 0
var _conta_ultima_paga_dia := -1
var _conta_ultima_paga_total := 0
var _conta_aviso_chegada_venc := -1
var _conta_aviso_vencimento_venc := -1
var _conta_aviso_atraso_dia := -1
var _conta_aviso_manha := ""
# K21/K22/K29 onda 2: presenca, incentivo e pesadelo
var _expressao_segurada_t := 0.0  # rosto nao/incentivo segurado
var _filho_reacao_t := 0.0        # reacao dele segurada
var livro_preto_hoje := false     # gancho K19 (livro de terror)
var _pesadelo_sorteado := false   # 1 sorteio por noite
var _pesadelo_dispara_min := -1.0
var _pesadelo_ativo := false
var _pesadelo_t := 0.0            # tempo chamando sem acolher
var _pesadelo_relaxou_colo := false
var _pesadelos_dia := 0
# K17: soneca da tarde + atencao dada/de menos no dia
var _soneca_feita_hoje := false
var _soneca_ativa := false
var _soneca_ate_min := -1.0
var _soneca_sonolento_avisado := false
var _soneca_desfecho := ""  # "" / "calmo" / "birra"
var _soneca_birra_ate_min := -1.0
var _soneca_inicio_min := -1.0  # supervisor: ida desistida
var _soneca_porta_avisado := false
var _atencao_dada_dia := 0.0
var _atencao_entorno_dia := 0.0  # bonus (vale dobrado)
var _atencao_divida_dia := 0.0
var _atencao_colo_dia := 0.0  # teto anti-farm do colo
# N05/N06 (2026-12-29, aprovados pelo Lukas): manha
# guiada do dia 1 de campanha NOVA, so pensamentos curtos
# pelo _avisar -- sem setas, sem travar input, ignoravel.
# Etapa: -1 desligada/fim, 0 acordar (aguarda levantar),
# 1 celular, 2 cafe do filho, 3 aguardando trabalho.
# Avanca por evento real (levantou, celular aberto/fechado,
# cafe cumprido, _trabalhando) e por tempo como rede de
# seguranca; fora de ordem pula p/ etapa coerente sem
# repreender. Nao persiste no save de proposito: carregar
# (CONTINUAR ou load no dia 1) encerra a sequencia em vez
# de reiniciar do zero; dia 2 nunca mostra.
var _manha_guiada_etapa := -1
var _manha_guiada_t := 0.0  # s reais na etapa atual
var _manha_guiada_celular_visto := false
var _manha_guiada_reapresentar := false
var _manha_guiada_segurado_t := 0.0  # crise do filho segura
var _onda2  # chuva_lista_tempo.gd (K30/K31/K36)
var _gato_lixo_quebra  # gato_lixo_quebra.gd (K34/K39)
var _ritual_noite  # historia_banho_foto_roupa.gd (C)
var _livros  # livros_armario.gd (K19)
var _banheiro  # banheiro_rotina.gd (Lista 7)


func setup(main) -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _main = main
    _jogador = main._jogador
    _filho = main._filho
    _gato = main._gato
    _rng.randomize()
    _sensibilidade_base = _jogador.sensibilidade_mouse
    _criar_ui()
    _criar_extras_casa()
    # onda 2: modulo filho (chuva/lista/tempo dela)
    _onda2 = ChuvaListaTempo.new()
    _onda2.name = "ChuvaListaTempo"
    add_child(_onda2)
    _onda2.setup(main, self)
    # onda 3: modulo filho (lixo da casa + coisa quebrando)
    _gato_lixo_quebra = GatoLixoQuebra.new()
    _gato_lixo_quebra.name = "GatoLixoQuebra"
    add_child(_gato_lixo_quebra)
    _gato_lixo_quebra.setup(main, self)
    # onda 3: modulo filho (historia/banho/foto/roupa)
    _ritual_noite = HistoriaBanhoFotoRoupa.new()
    _ritual_noite.name = "HistoriaBanhoFotoRoupa"
    add_child(_ritual_noite)
    _ritual_noite.setup(main, self)
    # K19: modulo filho (armario de livros por cor)
    _livros = LivrosArmario.new()
    _livros.name = "LivrosArmario"
    add_child(_livros)
    _livros.setup(main, self)
    # Lista 7: rotina do banheiro passo a passo (filho
    # desta logica, depois do ritual K24 que ela transforma)
    _banheiro = BanheiroRotina.new()
    _banheiro.name = "BanheiroRotina"
    add_child(_banheiro)
    _banheiro.setup(main, self)
    # T1.4: lente filha do main (nao da camera/HUD)
    _lente_estresse = LenteEstresseMod.criar(main,
        PrefsAcessibilidade.intensidade_lente())
    # T3.5: overlay filho do main, inerte sem gate/dev
    _casa_colapso = CasaColapsoMod.criar(main)
    # T3.8: pragas filhas do main, inertes sem gate/dev
    _pragas = PragasCasaMod.criar(main)
    # T4.1/T4.2: instancias inertes (gate desligado);
    # casa reusa colapso/pragas ja fiados, utensilios
    # T3.7 ainda sem nos registrados (A/B do Lukas)
    _utensilios_destruicao = \
        UtensiliosDestruicaoMod.criar(main)
    _registrar_utensilios_reais()
    _casa_destruida_final1 = \
        CasaDestruidaFinal1Mod.criar(main)
    _casa_destruida_final1.configurar(
        _casa_colapso, _utensilios_destruicao, _pragas)
    _cutscene_final1 = CutsceneFinal1Mod.criar(main)
    _saida_final1 = SaidaFinal1Mod.criar(main)
    _cutscene_final2 = CutsceneFinal2Mod.criar(main)
    _policiais_final2 = PoliciaisFinal2Mod.criar(main)
    _negacao_mae = NegacaoMaeMod.criar(main)
    _virada_sala_final2 = ViradaSalaFinal2Mod.criar(main)
    _folha_jornal_final2 = FolhaJornalFinal2Mod.criar(main)
    _saida_final2 = SaidaFinal2Mod.criar(main)
    _revelacao_prisao100 = \
        RevelacaoPrisao100Mod.criar(main)
    _revelacao_prisao100.configurar(
        _casa_colapso, _utensilios_destruicao, _pragas)
    _registrar_utensilios_revelacao()
    _cutscene_final3 = CutsceneFinal3Mod.criar(main)
    _cutscene_pracinha = CutscenePracinhaMod.criar(main)
    _cutscene_final1.terminou.connect(
        _ao_final1_terminou)
    _cutscene_final2.terminou.connect(
        _ao_final2_terminou)
    _cutscene_final3.terminou.connect(
        _ao_final3_terminou)
    _cutscene_pracinha.fala.connect(_ao_pracinha_fala)
    _cutscene_pracinha.terminou.connect(
        _ao_pracinha_terminou)
    if _main._fase_a and _main._fase_a.has_method(
            "tv_danca_desenho"):
        var tv_desenho = _main._fase_a.tv_danca_desenho()
        if tv_desenho and tv_desenho.has_signal(
                "desenho_final_100"):
            tv_desenho.desenho_final_100.connect(
                _ao_desenho_final_100)
    # T1.3: unico desconforto encenado/aprovado p/
    # campanha na conclusao; resto do catalogo T1.1
    # segue aguardando aprovacao um a um do Lukas
    _reaplicar_aprovacoes_desconfortos()
    # Desconfortos 2-4: encenacao inerte sem aprovacao
    _desconfortos = DesconfortosEncenacaoMod.criar(main)
    _desconfortos.configurar(
        main.get_node_or_null("/root/Audio"))
    # T1.3: preempcao do gato cancela o efeito no motor
    if _gato and _gato.has_signal("encarando_terminou"):
        _gato.encarando_terminou.connect(
            _ao_gato_encarando_terminou)
    if _main._rotina:
        _main._rotina.comeu.connect(_ao_comer)
        _main._rotina.gato_comeu.connect(_ao_gato_comer)
        _main._rotina.suco_bebido.connect(_ao_suco_bebido)
    if _main._casa:
        _main._casa.interativo_alternado.connect(
            _ao_casa_alternado)
    # Suite/screenshot nao ligam o dia sozinhos (quebraria os
    # checks das Fases A-C); PLAY normal liga ao entrar.
    var args := OS.get_cmdline_user_args()
    var teste := false
    for a in args:
        if a.begins_with("--teste") or a.begins_with("--validar") \
                or a.begins_with("--screenshot") \
                or a.begins_with("--medir"):
            teste = true
    # T1.2: motor nao nasce ligado sob suite/screenshot
    _inconsistencia_teste = teste
    # Fase E: CONTINUAR no menu deixa a bandeira; quem
    # carrega e o save_campanha (campanha nova nao atropela)
    if args.has("--teste-terror-a"):
        call_deferred("_teste_terror_a")
    elif args.has("--teste-manha-guiada"):
        call_deferred("_teste_manha_guiada")
    elif not teste and not FileAccess.file_exists(
            "user://continuar_campanha.flag"):
        call_deferred("iniciar_campanha")


# ---------- D1: relogio, fases, abertura, luz ----------

func iniciar_campanha() -> void:
    dia = 1
    favor_vizinha = FavorVizinha.new()  # K40 zera o ciclo
    _favor_visita_ativa = false
    semana_rotina = SemanaRotina.new()  # K8 zera disparos
    _visita_extra_domingo_ativa = false  # T2.5
    domingo_conclusao = DomingoConclusaoMod.new()  # K38
    escalada_estresse.limpar_campanha()  # T3.1 zera faixa
    escalada_financeira.limpar_campanha()  # T3.2
    escalada_trabalho.limpar_campanha()  # T3.3
    casa_termometro.limpar_campanha()  # T3.4
    if _casa_colapso:
        _casa_colapso.encerrar()  # T3.5 limpo
    if _pragas:
        _pragas.encerrar()  # T3.8 limpo
    alivios_estresse.limpar_campanha()  # T3.9
    if _casa_destruida_final1:
        _casa_destruida_final1.restaurar()  # T4.1 limpo
    if _cutscene_final1:
        _cutscene_final1.encerrar()  # T4.2 limpo
    if _cutscene_final2:
        _cutscene_final2.encerrar()  # T5.0 limpo
    if _policiais_final2:
        _policiais_final2.reset()  # T5.1 limpo
    if _negacao_mae:
        _negacao_mae.reset()  # T5.2 limpo
    if _virada_sala_final2:
        _virada_sala_final2.reset()  # T5.3 limpo
    if _folha_jornal_final2:
        _folha_jornal_final2.reset()  # T5.4 limpo
    if _revelacao_prisao100:
        _revelacao_prisao100.restaurar()  # T5.6 limpo
    if _cutscene_final3:
        _cutscene_final3.encerrar()  # T6.2 limpo
    if _cutscene_pracinha:
        _cutscene_pracinha.encerrar()  # T2.8 limpo
    final3_domingo = Final3DomingoMod.new()  # T6.1
    _final_pronto.clear()
    _final_rodando = false
    _final3_semana_encenada = 0
    _pracinha_cena_dia = 0
    _desenho_100_dia = 0
    _renda_garantida_dia = 0
    _destravar_cutscene()
    if _utensilios_destruicao:
        _utensilios_destruicao.encerrar()  # T3.7 limpo
    # T1.2: campanha nova zera tetos/cooldowns/tempo ativo;
    # aprovacao vigente: so gato_encarando (resto inerte
    # aguardando aprovacao um a um)
    motor_inconsistencia.limpar_campanha()
    _reaplicar_aprovacoes_desconfortos()
    _tempo_ativo_campanha_s = 0.0
    _inconsistencia_acum_s = 0.0
    _inconsistencia_ultimo_evento.clear()
    _passagens_comodo.clear()  # T1.3
    _comodo_anterior = ""
    if _desconfortos:
        _desconfortos.encerrar("campanha_nova")
    _urgente_estado = ""  # K16
    _urgente_dia = 0
    _urgente_modulo_estado.clear()
    if _urgente:
        _urgente.fechar()
    saldo = SALDO_INICIAL - DESPESAS_MES
    cobrancas_amanha.clear()
    _cobranca_saldo_ativa = false
    _energia_amanha_delta = 0.0
    _porta_trancada = false
    _luzes_acesas_ao_fechar = 0
    _ritual_ultimo.clear()
    _reiniciar_conta()  # K32: campanha nova zera a conta
    livro_preto_hoje = false
    _desabou = false
    # campanha nova nao herda a anterior: necessidades do
    # gato voltam ao padrao do _comecar_dia (caixa 40, nao
    # a cheia de ontem) e os modulos da onda 3 zeram --
    # sem isto o dia 1 nascia com quebra/lixo/caixa da
    # campanha passada pesando na organizacao
    gato_nec.clear()
    if _gato_lixo_quebra:
        _gato_lixo_quebra.reiniciar_campanha()
    if _ritual_noite:
        _ritual_noite.reiniciar_campanha()
    if _livros:
        _livros.reiniciar_campanha()  # K19: armario cheio
    if _banheiro:
        _banheiro.reiniciar_campanha()  # Lista 7
    _comecar_dia(true)
    # N06: a primeira mensagem do dia 1 e vida, nao conta --
    # saldo e contas do pacote inicial ficam no celular
    # (linha do dia 1 em _atualizar_celular). N05: comeca a
    # manha guiada; o pensamento reaparece uma vez quando o
    # poll voltar a rodar (cutscene de abertura e tela de
    # comandos pausam a logica, entao nao e atropelado).
    _manha_guiada_etapa = 0
    _manha_guiada_t = 0.0
    _manha_guiada_celular_visto = false
    _manha_guiada_reapresentar = true
    _manha_guiada_segurado_t = 0.0
    _main._avisar("05:30… levanta, mainha."
        + ((" · " + _conta_aviso_manha)
            if _conta_aviso_manha != "" else ""))


func _comecar_dia(abertura: bool) -> void:
    if dia != 1:
        _manha_guiada_etapa = -1  # N05: nunca repete dia 2+
    alivios_estresse.virar_dia(dia)  # T3.9 contagens do dia
    _passagens_comodo.clear()  # T1.3: repeticao e do dia
    _comodo_anterior = ""
    # K20: relacao filho x gato deriva um pouco a cada dia
    if _filho and _filho.has_method("filho_gato_novo_dia"):
        _filho.filho_gato_novo_dia()
    ativo = true
    estado = "abertura" if abertura else "dia"
    hora_min = 390.0 if _desabou else 330.0
    _desabou = false
    mae = {"energia": clampf(
            (55.0 if hora_min > 330.0 else 70.0)
            + _energia_amanha_delta, 30.0, 90.0),
        "fome": 60.0, "sede": 55.0, "higiene": 70.0,
        "banheiro": 30.0, "beleza": 55.0,
        "estresse": clampf(float(mae.get("estresse", 20.0))
            * 0.5 + dividas.size() * 2.0, 10.0, 60.0)}
    filho_nec = {"fome": 45.0, "sede": 40.0, "atencao": 35.0,
        "tedio": 25.0, "sono": 20.0, "higiene": 25.0,
        "banheiro": 35.0}
    if gato_nec.is_empty():
        gato_nec = {"comida": 55.0, "agua": 60.0, "caixa": 40.0}
    _energia_amanha_delta = 0.0
    # T3.1: estresse ao acordar (teto 60) e sinal de sono
    _estresse_acordar_dia = float(mae["estresse"])
    feito_dia.clear()
    tarefas_dia = 0
    descanso_real = 0.0
    momento_bom = ""
    _canal.clear()
    _cooldowns.clear()
    _estresse_critico_min = 0.0
    _chuveiro_alivio = 0.0
    _banho_descanso_dia = 0.0
    _cafe_dia = 0
    _cafe_segura_ate_min = -1.0
    _cafe_ultimo_min = -1.0
    _cafe_timer = 0.0
    _bocejos_dia = 0
    _proximo_bocejo_min = 0.0
    _bocejo_t = 0.0
    _devolucoes_dia = 0
    _cobranca_disparada_dia.clear()
    _expressao_segurada_t = 0.0
    _filho_reacao_t = 0.0
    _pesadelo_sorteado = false
    _pesadelo_dispara_min = -1.0
    _pesadelo_ativo = false
    _pesadelo_t = 0.0
    _pesadelo_relaxou_colo = false
    _pesadelos_dia = 0
    _soneca_feita_hoje = false
    _soneca_ativa = false
    _soneca_ate_min = -1.0
    _soneca_sonolento_avisado = false
    _soneca_desfecho = ""
    _soneca_birra_ate_min = -1.0
    _soneca_inicio_min = -1.0
    _soneca_porta_avisado = false
    _atencao_dada_dia = 0.0
    _atencao_entorno_dia = 0.0
    _atencao_divida_dia = 0.0
    _atencao_colo_dia = 0.0
    _filho_dorme_ate_min = 360.0
    _objeto_filho_t = 0.0
    if _objeto_no:
        _objeto_no.visible = false
    # trabalho: cartoes resetam/rebuild por dia, retomada e
    # teto por hora recomecam; painel nunca herda aberto
    _cartoes_ui.clear()
    _cartao_sel = -1
    _retomada_t = 0.0
    _bloco_interrompido = false
    _trabalhando_antes = false
    _aberturas_trabalho_dia = 0
    _trabalho_hora.clear()
    if _trabalho_painel:
        _trabalho_painel.visible = false
        _reconstruir_botoes_trabalho()
    if _leitura_painel:
        _leitura_painel.visible = false
    _evento_timer = _rng.randf_range(80.0, 130.0)
    _respiro_t = 0.0
    _telefone.clear()
    _escolha.clear()
    # K16: urgencia e do dia; nao herda aberta/aceita
    _urgente_estado = ""
    _urgente_modulo_estado.clear()
    _urgente_pausado_filho = false
    if _urgente:
        _urgente.fechar()
    # K40: favor pendente na porta ao virar o dia adia
    # suave (pedido volta depois de amanha; retribuicao
    # tenta hoje de novo), sem punir. O _fechar_dia ja
    # adiou no dia certo; aqui e rede de seguranca p/
    # load/proximo_dia sem passar pelo fechar
    if favor_vizinha.estado in ["pedido_na_porta",
            "aceito"]:
        favor_vizinha.recusar_ou_ignorar(dia - 1, false)
    elif favor_vizinha.estado == "retribuicao_na_porta":
        favor_vizinha.adiar_retribuicao(dia - 1)
    _favor_visita_ativa = false
    _visita_extra_domingo_ativa = false  # T2.5: nao herda
    _ultimo_aviso_demanda = -1
    if dia == 1 and dividas.is_empty():
        _criar_divida("brinquedo", "brinquedo no chão",
            "sala", Vector3(2.55, 0.06, -2.15),
            Color(0.95, 0.55, 0.20), Vector3(0.28, 0.12, 0.28))
        _criar_divida("roupa", "roupa no chão do quarto",
            "quarto", Vector3(7.35, 0.04, -4.55),
            Color(0.55, 0.45, 0.90), Vector3(0.42, 0.08, 0.34))
    _gerar_expectativas()
    _divida_raiz.visible = true
    _gato_extras.visible = true
    if _onda2:
        _onda2.ao_comecar_dia()  # K30/K36: chuva + tempo dela
    if _gato_lixo_quebra:
        _gato_lixo_quebra.ao_comecar_dia()  # K39: quebra do dia
    if _ritual_noite:
        _ritual_noite.ao_comecar_dia()  # K24/K18: custo leve
    if _livros:
        _livros.ao_comecar_dia()  # K19: influencia de ontem
    if _banheiro:
        _banheiro.ao_comecar_dia()  # Lista 7
    if abertura:
        _abertura_cama()
    # K32: chegada/vencimento/atraso avisam de manha (uma
    # vez cada, sem spam) e o atraso vira expectativa; quem
    # chama (proximo_dia/iniciar_campanha) junta o aviso ao
    # dele p/ um nao sobrescrever o outro no prompt
    _conta_aviso_manha = _conta_ao_comecar_dia()
    _atualizar_sol()
    _atualizar_celular(true)
    dia_comecou.emit(dia)


## Ela acorda na cama com o filho ao lado; sem travar quem so
## quer explorar: E/mover levanta e o dia anda igual.
func _abertura_cama() -> void:
    if not _main._pecas["cama_casal"]["colocada"]:
        estado = "dia"
        _main._avisar("A cama não está no lugar — dia começa "
            + "de pé mesmo assim")
        return
    _soltar_colo(false)
    _main._deitada_em = "cama_casal"
    _main._levantando = false
    _main._posicionar_deitada()
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = true
    _jogador.tocar_animacao(&"deitar", true)
    if _main._cobertor:
        _main._cobertor.visible = true
        _main._cobertor.position = Vector3.ZERO
    var cama: Dictionary = _main._pecas["cama_casal"]
    var centro: Vector3 = (cama["no"] as Node3D).global_position
    _filho_dorme_ate_min = 360.0
    _filho.forcar_dormindo(centro, float(cama["yaw"]))
    if _main._cobertor_filho:
        _main._cobertor_filho.visible = true
    _jogador.set_expressao(&"cansada")


## Modulo da onda 2 (K30/K31/K36) p/ quem precisa ler
## chuva/lista sem conhecer o preload (pedidos_filhas).
func modulo_onda2():
    return _onda2


## Modulo da onda 3 (K34/K39) p/ quem precisa ler
## lixo/quebra sem conhecer o preload.
func modulo_gato_lixo_quebra():
    return _gato_lixo_quebra

## Modulo da onda 3 (K18/K24/K28/K33) p/ quem precisa
## ler ritual/album/cesta sem conhecer o preload.
func modulo_ritual_noite():
    return _ritual_noite


## Modulo K19 (armario de livros) p/ quem precisa ler o
## livro da mao/historico sem conhecer o preload (K18).
func modulo_livros():
    return _livros


func filho_continua_dormindo() -> bool:
    return ativo and estado == "abertura" and hora_min < 355.0


func hora_texto() -> String:
    var total := clampi(int(hora_min), 0, 1439)
    return "%02d:%02d" % [total / 60, total % 60]


func fase_atual() -> String:
    for i in FASES.size():
        if hora_min < float(FASES[i][1]):
            return NOMES_FASE[i]
    return NOMES_FASE[NOMES_FASE.size() - 1]


func _taxa_min_por_seg() -> float:
    for f in FASES:
        if hora_min < float(f[1]):
            return float(f[1] - f[0]) / float(f[2])
    return 0.5


## Duracao real total do dia (soma das fases) = 45 min.
func duracao_dia_seg() -> float:
    var total := 0.0
    for f in FASES:
        total += float(f[2])
    return total


func cumprimento_hora() -> String:
    if hora_min < 720.0:
        return "Bom dia"
    if hora_min < 1080.0:
        return "Boa tarde"
    return "Boa noite"


func _atualizar_sol() -> void:
    var sol := _main.get_node_or_null("Sol") as DirectionalLight3D
    var amb := _main.get_node_or_null("WorldEnvironment") \
        as WorldEnvironment
    if sol and _sol_original.is_empty():
        _sol_original = {"rotation": sol.rotation,
            "energy": sol.light_energy, "color": sol.light_color}
    if amb and amb.environment and _ambiente_original.is_empty():
        _ambiente_original = {
            "energy": amb.environment.ambient_light_energy,
            "exposure": amb.environment.tonemap_exposure}
    if not ativo:
        return
    # arco simples: nasce leste, culmina ao meio-dia, some 19h
    var t := clampf((hora_min - 330.0) / (1140.0 - 330.0),
        0.0, 1.0)
    var altura := sin(t * PI)
    if sol:
        sol.rotation_degrees = Vector3(
            -18.0 - altura * 52.0, -35.0 + t * 110.0, 0.0)
        sol.light_energy = 0.12 + altura * 1.0
        sol.light_color = Color(1.0, 0.72 + altura * 0.22,
            0.55 + altura * 0.29)
    if amb and amb.environment:
        amb.environment.ambient_light_energy = \
            0.16 + altura * 0.22
        amb.environment.tonemap_exposure = 0.78 + altura * 0.16


func _restaurar_sol() -> void:
    var sol := _main.get_node_or_null("Sol") as DirectionalLight3D
    var amb := _main.get_node_or_null("WorldEnvironment") \
        as WorldEnvironment
    if sol and not _sol_original.is_empty():
        sol.rotation = _sol_original["rotation"]
        sol.light_energy = _sol_original["energy"]
        sol.light_color = _sol_original["color"]
    if amb and amb.environment \
            and not _ambiente_original.is_empty():
        amb.environment.ambient_light_energy = \
            _ambiente_original["energy"]
        amb.environment.tonemap_exposure = \
            _ambiente_original["exposure"]


# ---------- D2/D3/D4/D5: tick das necessidades ----------

func _process(delta: float) -> void:
    # trava de cutscene reaplicada todo frame, mesmo
    # com a arvore pausada (leitura dos finais)
    _aplicar_trava_cutscene()
    if not ativo:
        return
    if _cutscene_travada != "":
        return  # cena manda: relogio do dia parado
    if get_tree().paused:
        return  # pausa/leitura modais: relogio e mundo param
    _tempo_real += delta
    _celular_t += delta
    # T1.2: tempo ativo da campanha (leitura nao conta)
    if estado in ["abertura", "dia"]:
        _tempo_ativo_campanha_s += delta
    if estado == "leitura":
        _atualizar_prompt_logica()
        return
    var min_jogo := delta * _taxa_min_por_seg()
    _avancar(min_jogo, delta)
    _poll_interacoes(delta)
    _poll_trabalho(delta)
    _poll_manha_guiada(delta)  # N05: so dia 1, sem travar
    _poll_urgente(delta)  # K16
    _poll_semana()
    _poll_eventos(delta)
    _poll_inconsistencia(delta)  # T1.2/T1.3 gato encarando
    _tick_utensilios(delta)  # T3.7 desgaste gradual
    # T1.4: lente le o estresse vivo; modal congela subida
    if _lente_estresse:
        _lente_estresse.atualizar(delta,
            float(mae.get("estresse", 0.0)),
            {"pausado": false,
                "modal": _main._modal_aberto()})
    # T3.5: colapso gradual a 1 Hz (inerte sem gate/dev)
    if _casa_colapso:
        _colapso_acum_s += delta
        if _colapso_acum_s >= 1.0:
            var passo := _colapso_acum_s
            _colapso_acum_s = 0.0
            _casa_colapso.atualizar(passo, {
                "estresse": float(mae.get(
                    "estresse", 0.0)),
                "faixa_escalada": escalada_estresse.faixa})
    # T3.8: pragas a 1 Hz (inerte sem gate/dev; sujeira
    # manda, estresse acompanha; some ao limpar)
    if _pragas:
        _pragas_acum_s += delta
        if _pragas_acum_s >= 1.0:
            var passo_p := _pragas_acum_s
            _pragas_acum_s = 0.0
            _pragas.atualizar(passo_p, {
                "estresse": float(mae.get(
                    "estresse", 0.0)),
                "sujeira_por_comodo":
                    _main._casa.sujeira_por_comodo()
                    if _main._casa else {},
                "nivel_lixo":
                    _gato_lixo_quebra.nivel_lixo()
                    if _gato_lixo_quebra else 0.0,
                "tempo_ativo_s":
                    _tempo_ativo_campanha_s,
                "pos_jogador":
                    _main._jogador.global_position
                    if _main._jogador else Vector3.ZERO})
    _atualizar_corpo(delta)
    _atualizar_celular()
    _atualizar_prompt_logica()
    _checar_final1_estresse_100()


## Avanca o relogio e tudo que decai com ele. F8 e os testes
## chamam com minutos de jogo; delta_real alimenta canais.
func avancar_minutos_jogo(minutos: float) -> void:
    if ativo and estado != "leitura" \
            and not get_tree().paused:
        _avancar(minutos, 0.0)
        _atualizar_sol()
        _atualizar_celular(true)
        _checar_final1_estresse_100()


func _avancar(min_jogo: float, delta_real: float) -> void:
    var antes := hora_min
    # teto do relogio: hora nunca passa de 23:30
    min_jogo = minf(min_jogo, maxf(HORA_TETO_DIA - hora_min,
        0.0))
    hora_min = minf(hora_min + min_jogo, HORA_TETO_DIA)
    var h := min_jogo / 60.0
    # mae (Biblia 5.2)
    if _main._deitada_em != "":
        mae["energia"] = clampf(mae["energia"] + 18.0 * h,
            0.0, 100.0)  # cochilo/dormir
        if estado == "dia" and hora_min >= 720.0:
            descanso_real += delta_real * 0.5
    elif _main._sentado_em != "":
        mae["energia"] = clampf(mae["energia"] + 3.0 * h,
            0.0, 100.0)
        # "tempo pra mim" so descansando de verdade: sofa,
        # nunca cadeira do escritorio/trabalhando
        if _main._sentado_em == "sofa" and not _trabalhando():
            descanso_real += delta_real
    else:
        # K37: com cafe segurando, a queda cai a 1/4 no bloco
        var queda := 1.5 if cafe_segurando() else 6.0
        mae["energia"] = clampf(mae["energia"] - queda * h,
            0.0, 100.0)
    mae["fome"] = clampf(mae["fome"] - 8.0 * h, 0.0, 100.0)
    mae["sede"] = clampf(mae["sede"] - 10.0 * h, 0.0, 100.0)
    mae["higiene"] = clampf(mae["higiene"] - 4.0 * h, 0.0, 100.0)
    mae["banheiro"] = clampf(mae["banheiro"] + 12.0 * h,
        0.0, 100.0)
    if mae["higiene"] < 40.0:
        mae["beleza"] = clampf(mae["beleza"] - 3.0 * h,
            0.0, 100.0)
    # estresse: caos, fundo das necessidades, filho, alivio
    var caos := 100.0 - organizacao()
    var delta_estresse := caos / 25.0 * h
    if mae["fome"] < 15.0:
        delta_estresse += 3.0 * h
    if mae["sede"] < 25.0:
        delta_estresse += 2.0 * h
    if mae["banheiro"] > 80.0:
        delta_estresse += 4.0 * h
    if mae["energia"] < 25.0:
        delta_estresse += 2.0 * h
    if mae["beleza"] < 40.0:
        delta_estresse += 1.0 * h  # aperto leve interno
    if mae["beleza"] > 70.0:
        delta_estresse -= 1.0 * h
    var degrau := degrau_demanda_filho()
    if degrau == 3:
        delta_estresse += 12.0 * h + 0.10 * delta_real
    elif degrau == 2:
        delta_estresse += 4.0 * h
    elif organizacao() > 70.0 and degrau == 0:
        delta_estresse -= 1.5 * h
    if _main._sentado_em == "sofa":
        delta_estresse -= 6.0 * h
    mae["estresse"] = clampf(mae["estresse"] + delta_estresse,
        0.0, 100.0)
    _checar_bocejo()
    if _porta_trancada and _porta_entrada_aberta():
        _porta_trancada = false  # abriu a porta = destrancou
    # K17: atencao de menos = urgencia alta sustentada
    # (degrau 2+) enquanto acordado e fora da soneca
    if not _soneca_ativa and not _filho.esta_dormindo() \
            and not favor_vizinha.filho_pausado(dia,
                hora_min) \
            and float(filho_nec.get("atencao", 0.0)) \
                > ATENCAO_DIVIDA_LIMIAR:
        _atencao_divida_dia += (float(filho_nec["atencao"])
            - ATENCAO_DIVIDA_LIMIAR) \
            / (100.0 - ATENCAO_DIVIDA_LIMIAR) \
            * ATENCAO_DIVIDA_TAXA * h
    # filho (urgencias 0..100; dormindo quase nao sobem)
    if _soneca_ativa:
        # K17: soneca pausa a demanda; sono cai, o resto
        # quase nao sobe -- a tarde e da mae
        filho_nec["sono"] = clampf(filho_nec["sono"]
            - 40.0 * h, 0.0, 100.0)
        for k in ["fome", "sede", "banheiro"]:
            filho_nec[k] = clampf(float(filho_nec[k])
                + 1.0 * h, 0.0, 100.0)
    elif not _filho.esta_dormindo():
        var atencao_extra := 1.6 if _trabalhando() else 1.0
        filho_nec["fome"] = clampf(filho_nec["fome"] + 7.0 * h,
            0.0, 100.0)
        filho_nec["sede"] = clampf(filho_nec["sede"] + 9.0 * h,
            0.0, 100.0)
        # K40: vizinha com o filho = atencao/tedio parados
        # (fome/sede/sono/higiene/banheiro cobram normal)
        if not favor_vizinha.filho_pausado(dia, hora_min):
            filho_nec["atencao"] = clampf(
                filho_nec["atencao"]
                + 10.0 * atencao_extra * h, 0.0, 100.0)
            filho_nec["tedio"] = clampf(
                filho_nec["tedio"] + 8.0 * h, 0.0, 100.0)
        filho_nec["sono"] = clampf(filho_nec["sono"]
            + (9.0 if hora_min > 1050.0 else 4.0) * h, 0.0, 100.0)
        filho_nec["higiene"] = clampf(filho_nec["higiene"]
            + 3.0 * h, 0.0, 100.0)
        filho_nec["banheiro"] = clampf(filho_nec["banheiro"]
            + 8.0 * h, 0.0, 100.0)
    # gato
    gato_nec["comida"] = clampf(gato_nec["comida"]
        - (2.0 if _main._fase_a.tigela_gato_cheia() else 6.0) * h,
        0.0, 100.0)
    gato_nec["agua"] = clampf(gato_nec["agua"] - 7.0 * h,
        0.0, 100.0)
    gato_nec["caixa"] = clampf(gato_nec["caixa"] + 6.0 * h,
        0.0, 100.0)
    # K11/K27: nivel da agua le na tigela; planta murcha
    # com as horas (sem relogio proprio)
    _main._fase_a.definir_agua_gato(gato_nec["agua"] / 100.0)
    var planta = _main._fase_a.planta_termometro()
    if planta:
        planta.decair(h)
    # K30: chuva suja mais rapido (roupa/pele molhada dela
    # e dele; K10 depois le isso na roupa) e a planta bebe
    # da janela — sem relogio nem moeda novos
    if _onda2 and _onda2.chuva_ativa():
        mae["higiene"] = clampf(mae["higiene"] - 2.0 * h,
            0.0, 100.0)
        if not _filho.esta_dormindo():
            filho_nec["higiene"] = clampf(
                filho_nec["higiene"] + 2.5 * h, 0.0, 100.0)
        if planta:
            planta.umidade = minf(100.0,
                planta.umidade + 4.0 * h)
    # K34/K39: lixo cheirando e torneira/chuveiro pingando
    # cobram com as horas (sem relogio nem moeda novos)
    if _gato_lixo_quebra:
        _gato_lixo_quebra.avancar(h)
    if _cafe_timer > 0.0:
        _cafe_timer -= delta_real
    _checar_soneca_tarde()  # K17 antes da ancora de acordar
    # ancoras
    if _filho.esta_dormindo() and not _soneca_ativa \
            and hora_min >= _filho_dorme_ate_min \
            and hora_min < HORA_FECHAR_DEITAR \
            and estado in ["abertura", "dia"]:
        _filho.acordar()
        if _main._cobertor_filho:
            _main._cobertor_filho.visible = false
        _main._avisar("%s — o filho acordou" % hora_texto())
        filho_nec["atencao"] = maxf(filho_nec["atencao"], 50.0)
    if estado == "abertura" and _main._deitada_em == "":
        estado = "dia"
    _checar_expectativas()
    _atualizar_expressao_filho()
    # estresse >90 sustentado desaba (Biblia 5.3), com aviso
    # e custo: 20 min de jogo acima de 90 fecha o dia
    if mae["estresse"] > 90.0 and estado in ["abertura",
            "dia"] and _main._deitada_em == "":
        if _estresse_critico_min == 0.0:
            _main._avisar("Estresse no limite — ela vai "
                + "desabar se não parar")
        _estresse_critico_min += min_jogo
    elif mae["estresse"] <= 88.0:
        _estresse_critico_min = 0.0
    # fim de dia: deitar >=21:00 (antes e cochilo, mesmo
    # cruzando 18:30), desabar, ou teto 23:30 -- inclusive
    # sem nunca levantar da cama (estado abertura)
    if estado in ["abertura", "dia"]:
        if _main._deitada_em != "" \
                and hora_min >= HORA_FECHAR_DEITAR:
            _fechar_dia(false)
        elif _estresse_critico_min >= 20.0:
            _desabou = true
            _main._avisar("Ela desabou de estresse onde "
                + "estava…")
            _fechar_dia(true)
        elif mae["energia"] <= 2.0 \
                and _main._deitada_em == "":
            _desabou = true
            _main._avisar("Ela desabou de exaustão onde "
                + "estava…")
            _fechar_dia(true)
        elif hora_min >= HORA_TETO_DIA:
            _desabou = _main._deitada_em == ""
            if _desabou:
                _main._avisar("23:30 — ela desabou onde "
                    + "estava…")
            _fechar_dia(_desabou)
    _checar_pesadelo()
    _atualizar_sol()


func _trabalhando() -> bool:
    return _main._casa != null and _main._casa.trabalhando()


# ---------- N05: manha guiada do dia 1 ----------

## Pensamentos curtos da mae pelo canal de aviso existente.
## So roda no _process da logica: pausa, leitura, cutscene
## de abertura e tela de comandos congelam o poll junto com
## o relogio, entao nenhum pensamento nasce atras de modal.
## Demanda em crise (degrau 3) segura a troca de pensamento
## por ate 30 s -- a demanda fala primeiro, sem briga.
func _poll_manha_guiada(delta: float) -> void:
    if _manha_guiada_etapa < 0:
        return
    if dia != 1 or estado not in ["abertura", "dia"]:
        _manha_guiada_etapa = -1
        return
    _manha_guiada_t += delta
    if _celular_aberto_manha():
        _manha_guiada_celular_visto = true
    # fora de ordem sem repreensao: foi trabalhar antes do
    # cafe/celular -> pensamento do trabalho e encerra
    if _trabalhando():
        if _manha_pode_pensar(delta):
            _main._avisar(
                "Agora o trabalho. Se ele chamar, eu paro.")
            _manha_guiada_etapa = -1
        return
    # cafe ja feito antes da etapa dele: pula o pensamento
    # do cafe e so aguarda o trabalho, em silencio
    if _manha_guiada_etapa in [0, 1] \
            and _cafe_filho_cumprido():
        _ir_etapa_manha(3)
        return
    match _manha_guiada_etapa:
        0:  # acordar: aguarda levantar da cama
            if _manha_guiada_reapresentar:
                # 1a vez que o poll roda pos-abertura/comandos
                _manha_guiada_reapresentar = false
                if _main._deitada_em != "":
                    _main._avisar("05:30… levanta, mainha.")
                    return
            if _main._deitada_em == "" and estado == "dia":
                if not _manha_pode_pensar(delta):
                    return
                if _manha_guiada_celular_visto:
                    _ir_etapa_manha(2)
                    _main._avisar("Primeiro o café dele. "
                        + "Na cozinha, o prompt mostra "
                        + "o passo. Depois eu penso em mim.")
                else:
                    _ir_etapa_manha(1)
                    _main._avisar(_texto_celular_manha())
            elif _manha_guiada_t >= 240.0:
                # rede de seguranca: 4 min deitada sem
                # levantar encerra em silencio, sem prender
                _manha_guiada_etapa = -1
        1:  # celular: aguarda abrir/ver, ou tempo curto
            var viu_e_fechou := _manha_guiada_celular_visto \
                and not _celular_aberto_manha()
            # tempo curto sem abrir; aberto, espera fechar
            # (ler o celular nao e atropelado), teto 120 s
            if viu_e_fechou \
                    or (_manha_guiada_t >= 45.0
                        and not _celular_aberto_manha()) \
                    or _manha_guiada_t >= 120.0:
                if not _manha_pode_pensar(delta):
                    return
                _ir_etapa_manha(2)
                _main._avisar("Primeiro o café dele. "
                    + "Na cozinha, o prompt mostra "
                    + "o passo. Depois eu penso em mim.")
        2:  # cafe do filho: aguarda cumprir, ou tempo
            if _cafe_filho_cumprido() \
                    or _manha_guiada_t >= 240.0:
                _ir_etapa_manha(3)
        3:  # aguardando trabalho (pensamento so ao sentar)
            if _manha_guiada_t >= 360.0 or hora_min >= 720.0:
                _manha_guiada_etapa = -1


func _ir_etapa_manha(etapa: int) -> void:
    _manha_guiada_etapa = etapa
    _manha_guiada_t = 0.0
    _manha_guiada_segurado_t = 0.0


## Crise do filho (degrau 3) fala primeiro: segura o
## pensamento ate a crise baixar, no maximo 30 s.
func _manha_pode_pensar(delta: float) -> bool:
    if degrau_demanda_filho() < 3:
        _manha_guiada_segurado_t = 0.0
        return true
    _manha_guiada_segurado_t += delta
    return _manha_guiada_segurado_t >= 30.0


func _celular_aberto_manha() -> bool:
    return _main._fase_a != null \
        and _main._fase_a.celular_visivel()


func _cafe_filho_cumprido() -> bool:
    if "filho comeu" in feito_dia:
        return true
    for e in expectativas:
        if String(e.get("id", "")) == "cafe_filho" \
                and String(e.get("estado", "")) == "cumprida":
            return true
    return false


## Ensina o botao do celular conforme o dispositivo
## preferido/detectado (mesma fonte da tela de comandos).
func _texto_celular_manha() -> String:
    match TelaComandosScript.dispositivo_atual():
        "controle":
            return "Deixa eu ver o celular rapidinho. (△)"
        "touch":
            return "Deixa eu ver o celular rapidinho. " \
                + "(ícone do celular no topo)"
        _:
            return "Deixa eu ver o celular rapidinho. (C)"


func demanda_filho() -> Dictionary:
    var pior := "atencao"
    var valor := -1.0
    # K40: no bloco da vizinha so atencao/tedio pausam --
    # degrau, texto do pedido, prompt T e celular leem a
    # pior das OUTRAS necessidades (o resto cobra igual)
    var pausado: bool = favor_vizinha.filho_pausado(
        dia, hora_min)
    for k in filho_nec:
        if pausado and k in ["atencao", "tedio"]:
            continue
        if float(filho_nec[k]) > valor:
            valor = float(filho_nec[k])
            pior = k
    return {"tipo": pior, "valor": valor}


func degrau_demanda_filho() -> int:
    if _soneca_ativa or _filho.esta_dormindo() or _colo:
        return 0
    var v := float(demanda_filho()["valor"])
    if v >= 85.0:
        return 3
    if v >= 65.0:
        return 2
    if v >= 45.0:
        return 1
    return 0


func _texto_demanda() -> String:
    match String(demanda_filho()["tipo"]):
        "fome":
            return "o filho está com fome"
        "sede":
            return "o filho pede água"
        "sono":
            return "o filho está com sono"
        "banheiro":
            return "o filho precisa do banheiro"
        "higiene":
            return "o filho precisa se limpar/trocar"
        "tedio":
            return "o filho está entediado"
        _:
            return "o filho quer atenção"


func _atualizar_expressao_filho() -> void:
    if _filho.esta_dormindo() or _filho.sentado_em != "":
        return
    if _filho_rindo_t > 0.0 or _filho_reacao_t > 0.0:
        return  # rindo/reagindo ao nao/incentivo: nao atropela
    # K17: sonolento le no rosto antes de deitar (a birra/
    # crise de degrau 3 continua mandando mais que o sono)
    if _sonolento_tarde() and degrau_demanda_filho() < 3:
        if _filho_expressao_chave != "soneca_sonolento":
            _filho_expressao_chave = "soneca_sonolento"
            _filho.set_expressao(&"sonolento")
        return
    var degrau := degrau_demanda_filho()
    var chave := "degrau%d" % degrau
    if chave == _filho_expressao_chave:
        return
    _filho_expressao_chave = chave
    match degrau:
        3:
            _filho.set_expressao(&"chorando")
            if _ultimo_aviso_demanda != 3:
                _ultimo_aviso_demanda = 3
                _main._avisar(("Crise: %s — choro contínuo. "
                    + "T perto dele atende/colo")
                    % _texto_demanda())
        2:
            _filho.set_expressao(&"bravo")
            if _ultimo_aviso_demanda != 2:
                _ultimo_aviso_demanda = 2
                _main._avisar("Pedido: %s" % _texto_demanda())
        1:
            _filho.set_expressao(&"manhoso")
        _:
            _filho.set_expressao(&"neutra")
            _ultimo_aviso_demanda = -1


func _devolucao_filho(qualidade: String) -> void:
    _filho_rindo_t = 3.0
    _filho.set_expressao(&"rindo")
    _filho_expressao_chave = "rindo"
    # devolucao repetida no mesmo dia rende cada vez menos
    # estresse (colo/atender/objeto nao farmam alivio)
    var fator_dev: float = [1.0, 0.5, 0.25, 0.0][
        mini(_devolucoes_dia, 3)]
    _devolucoes_dia += 1
    mae["estresse"] = clampf(mae["estresse"]
        - (6.0 if qualidade == "bem" else 4.0) * fator_dev,
        0.0, 100.0)
    if momento_bom == "":
        momento_bom = "o filho riu no colo/atendimento"
    _main._avisar("Ele riu — silêncio bom depois do pedido")


# ---------- helpers correcao Fase D ----------

func _registrar_feito(texto: String) -> void:
    if texto != "" and texto not in feito_dia:
        feito_dia.append(texto)


## Cooldown anti-spam em tempo real de jogo (pausa congela
## _tempo_real junto). Retorna true e arma se ja liberou.
func _cooldown_pronto(nome: String, segundos: float) -> bool:
    if _tempo_real < float(_cooldowns.get(nome, -999.0)):
        return false
    _cooldowns[nome] = _tempo_real + segundos
    return true


func _cooldown_restante(nome: String) -> float:
    return maxf(float(_cooldowns.get(nome, -999.0))
        - _tempo_real, 0.0)


## Estado da mae que bloqueia T/colo/Y/B/telefone sem custo:
## deitada, vaso, trabalhando, preparando, telefone, roupa.
## Sentada NAO entra aqui (telefone levanta; colo bloqueia
## a parte). "" = livre.
func _motivo_mae_ocupada_logica() -> String:
    if _main._deitada_em != "":
        return "ela está deitada — levanta primeiro (E)"
    if _main._casa and _main._casa.usando_vaso():
        return "ela está no vaso — termina primeiro"
    if _trabalhando():
        return "ela está trabalhando — levanta do PC primeiro"
    if _main._preparando:
        return "ela está preparando bebida — para primeiro (E)"
    if _main._telefone_ativo:
        return "ela está no telefone"
    if _main._casa and _main._casa.trocando_roupa():
        return "ela está pensando na roupa"
    return ""


func prompt_visivel() -> bool:
    return _prompt_logica != null and _prompt_logica.visible \
        and _prompt_logica.text != ""


## Tecla manual [dev] nao fura respiro nem empilha evento.
func evento_bloqueado_manual() -> bool:
    return _respiro_t > 0.0 or not _telefone.is_empty() \
        or not _escolha.is_empty() \
        or (_main._visita != null and _main._visita.ativo())



# ---------- trava de cutscene + fiacao terror ----------
## Aprovados em campanha (2026-12-30): gato + D2/D4/D5/D6
## com sting de violino; D3 cautela, D7/D9/D11/D12 recusados,
## D8/D10 adiados. Reaplicar apos setup, campanha
## nova e load (aplicar_save zera aprovacoes).
func _reaplicar_aprovacoes_desconfortos() -> void:
    if motor_inconsistencia:
        motor_inconsistencia.definir_aprovados(
            motor_inconsistencia.APROVADOS_CAMPANHA)


## Trava input/camera da mae e o relogio do dia
## durante a cena; atores animam mesmo com a arvore
## pausada pela leitura (finais). _process reaplica
## congelado_modal todo frame (main recalcula no
## fechamento da leitura e sobrescreveria a trava).
func _travar_cutscene(nome: String,
        atores_always := true) -> void:
    _cutscene_travada = nome
    _process_modes_antes.clear()
    if atores_always:
        for no in [_jogador, _filho]:
            if no and is_instance_valid(no):
                _process_modes_antes[no] = no.process_mode
                no.process_mode = \
                    Node.PROCESS_MODE_ALWAYS
        # Final 3: a copia espelhada (pedidos_filhas, do
        # agente B) e PAUSABLE e congelaria o reflexo na
        # pausa da leitura; ALWAYS so durante a cena,
        # restaurado em _destravar_cutscene
        if nome == "final3" and _main \
                and _main.get("_pedidos") != null:
            var pedidos = _main.get("_pedidos")
            _process_modes_antes[pedidos] = \
                pedidos.process_mode
            pedidos.process_mode = \
                Node.PROCESS_MODE_ALWAYS
    _aplicar_trava_cutscene()


func _aplicar_trava_cutscene() -> void:
    if _cutscene_travada == "":
        return
    if _jogador:
        _jogador.congelado_modal = true
        _jogador.velocity = Vector3.ZERO


func _destravar_cutscene() -> void:
    _cutscene_travada = ""
    for no in _process_modes_antes:
        if is_instance_valid(no):
            no.process_mode = _process_modes_antes[no]
    _process_modes_antes.clear()
    if _main and _main.has_method(
            "_atualizar_congelamento_modal"):
        _main._atualizar_congelamento_modal()
    elif _jogador:
        _jogador.congelado_modal = false


## Utensilios reais da cozinha (nos da rotina) no
## modulo de destruicao T3.7: desgaste gradual com
## estresse/sujeira e uniforme 100% nos finais.
func _registrar_utensilios_reais() -> void:
    if not _utensilios_destruicao:
        return
    var itens: Dictionary = {}
    if _main._rotina:
        var bruto = _main._rotina.get("_itens")
        if bruto is Dictionary:
            itens = bruto
    var mapa := {
        "panela_guardada": "panela",
        "prato_mae": "prato", "prato_filho": "prato",
        "copo_mae": "copo", "copo_filho": "copo",
        "xicara_mae": "xicara",
        "xicara_filho": "xicara",
        "talher_mae": "talher",
        "talher_filho": "talher"}
    for id in mapa:
        var no: Node3D = null
        if itens.has(id):
            no = itens[id].get("no")
        elif _main._fase_a and _main._fase_a.tem_item(id):
            no = _main._fase_a.item(id).get("no")
        if no:
            _utensilios_destruicao.registrar(
                id, no, mapa[id])


func _registrar_utensilios_revelacao() -> void:
    if not _revelacao_prisao100 \
            or not _utensilios_destruicao:
        return
    for id in _utensilios_destruicao.ids_registrados():
        var entrada: Dictionary = \
            _utensilios_destruicao.entrada(id)
        _revelacao_prisao100.registrar_utensilio(
            id, entrada.get("no"),
            String(entrada.get("tipo", "")))


## Tick 1 Hz do desgaste gradual (teto 0,72 fora dos
## finais; 1,0 so na revelacao/colapso).
func _tick_utensilios(delta: float) -> void:
    if not _utensilios_destruicao or not ativo \
            or estado != "dia":
        return
    _utensilios_acum_s += delta
    if _utensilios_acum_s < 1.0:
        return
    var passo := _utensilios_acum_s
    _utensilios_acum_s = 0.0
    _utensilios_destruicao.atualizar(passo, {
        "estresse": float(mae.get("estresse", 0.0)),
        "sujeira": clampf(1.0 - organizacao() / 100.0,
            0.0, 1.0),
        "faixa_escalada": maxi(
            escalada_estresse.faixa,
            escalada_financeira.faixa)})


## Fala da pracinha no balao existente da Fase A.
func _ao_pracinha_fala(quem: String, texto: String) -> void:
    if not _main._fase_a \
            or not _main._fase_a.has_method("mostrar_fala"):
        return
    if quem == "filho" and _filho:
        _main._fase_a.mostrar_fala(_filho, texto, 3.5, 1.45)
    elif _jogador:
        _main._fase_a.mostrar_fala(
            _jogador, texto, 3.5, 1.85)


func _ao_pracinha_terminou(_pulada: bool) -> void:
    _destravar_cutscene()
    if _filho:
        _filho.definir_ativo(true)
    if _main._fase_a and _main._fase_a.has_method(
            "esconder_fala"):
        _main._fase_a.esconder_fala()


## Sol fechou a 100%: e o marco visual do gatilho.
## Correcao do Lukas (2026-12-30): estresse em 100%
## dispara o Final 1 a qualquer momento, sem esperar
## dias de escalada nem o fechamento do dia. O sol
## colado e suficiente, mas nao necessario: quem
## manda e o estresse vivo (ver _checar_final1_
## estresse_100, chamado todo frame do dia).
func _ao_desenho_final_100(dia_desenho: int) -> void:
    _desenho_100_dia = dia_desenho
    _checar_final1_estresse_100()


## Gatilho do Final 1 (Colapso) pela trilha do
## estresse -- correcao do Lukas (2026-12-30):
## chegou a 100%, dispara na hora, em qualquer dia
## (inclusive domingo e primeira hora: ele revogou
## a espera; 100% = dispara). Sem sustentacao, sem
## faixa de escalada, sem fechar o dia antes.
## Protecoes que ficam: os avisos legiveis do caminho
## (>90 avisa "vai desabar", musica/zumbido/coracao/
## lente/desenhos sobem antes), pausa/modal/cutscene
## em curso adiam so ate destravar (o poll retoma no
## frame seguinte), e a escrita atomica da saida
## (saida_final1) continua antes da cena. A escalada
## T3.1 segue existindo como leitura/aviso e caminho
## de fechamento, mas nao e mais a porta do final.
func _checar_final1_estresse_100() -> bool:
    if _final_rodando or _cutscene_travada != "":
        return false
    if estado not in ["abertura", "dia"]:
        return false
    if mae.is_empty() or float(mae.get(
            "estresse", 0.0)) < 100.0:
        return false
    _final_pronto["final1"] = true
    return _disparar_final_pronto()


# ---------- T1.2: motor de inconsistencia rara ----------
## Ligacao inerte: nenhum item aprovado = nenhum evento.
## Avaliacao estrangulada a 1 Hz; com efeito ativo (T1.3)
## o tick roda por frame p/ cancelar limpo na hora que
## uma janela critica entrar. Sem _avisar/prompt/HUD e
## sem consumir o _rng da logica (determinismo da suite).
func _poll_inconsistencia(delta: float) -> void:
    if _inconsistencia_teste:
        return
    if motor_inconsistencia.esta_ativo():
        _inconsistencia_acum_s = 0.0
        _registrar_eventos_inconsistencia(
            motor_inconsistencia.tick(delta,
                _contexto_inconsistencia()))
        return
    _inconsistencia_acum_s += delta
    if _inconsistencia_acum_s < 1.0:
        return
    var passo := _inconsistencia_acum_s
    _inconsistencia_acum_s = 0.0
    _contar_passagem_comodo()  # T1.3 repeticao >= 3
    _registrar_eventos_inconsistencia(
        motor_inconsistencia.tick(passo,
            _contexto_inconsistencia()))


func _registrar_eventos_inconsistencia(
        eventos: Array) -> void:
    # T1.3: encena o gato encarando. Desconfortos 2-4
    # (som/musica/objeto) encenados p/ A/B, mas seguem
    # aprovado=false: em campanha nunca chegam aqui, so
    # pelo F7/forcar_para_teste ate o Lukas aprovar um
    # a um. Demais ids so registram.
    for e in eventos:
        if not (e is Dictionary):
            continue
        _inconsistencia_ultimo_evento = e
        var id := String(e.get("id", ""))
        var tipo := String(e.get("tipo", ""))
        if id == "gato_encarando" and _gato:
            if tipo == "iniciou":
                if not _gato.iniciar_encarando(
                        float(e.get("duracao_s", 6.0))):
                    _inconsistencia_ultimo_evento = \
                        motor_inconsistencia.cancelar(
                            "gato_indisponivel")[0]
                else:
                    Audio.violino_terror(
                        motor_inconsistencia.intensidade)
            elif tipo in ["terminou", "cancelou"]:
                var motivo := String(e.get("motivo", ""))
                _gato.encerrar_encarando(
                    motivo if motivo != "" else tipo)
        elif id in DesconfortosEncenacaoMod.IDS \
                and _desconfortos:
            if tipo == "iniciou":
                if not _desconfortos.iniciar(id,
                        float(e.get("duracao_s", 0.0)),
                        motor_inconsistencia.intensidade,
                        _ctx_desconforto(id)):
                    _inconsistencia_ultimo_evento = \
                        motor_inconsistencia.cancelar(
                            "encenacao_indisponivel")[0]
            elif tipo in ["terminou", "cancelou"]:
                _desconfortos.encerrar(tipo)


## Contexto de encenacao dos desconfortos 2-4. Objeto:
## xicara da sala pousada na mesa de centro, copia so
## surge fora do campo de visao da mae (catalogo).
func _ctx_desconforto(id: String) -> Dictionary:
    if id != "objeto_duplicado" or not _main._casa \
            or not _main._pecas.has("mesa_centro"):
        return {}
    var original: Node3D = _main._casa.objeto_no(
        "xicara_sala")
    if not original or not _jogador:
        return {}
    var para_objeto: Vector3 = (original.global_position
        - _jogador.global_position)
    para_objeto.y = 0.0
    var frente: Vector3 = -_jogador.global_transform.basis.z
    frente.y = 0.0
    var fora: bool = para_objeto.length() < 0.01 \
        or frente.normalized().dot(
            para_objeto.normalized()) < 0.35
    return {"original": original,
        "pai_esperado": _main._pecas["mesa_centro"]["no"],
        "fora_de_vista": fora}


## T1.3: tigela/interacao/desativado preemptam o encarar
## no gato; o motor cancela junto (cooldown/teto contam).
func _ao_gato_encarando_terminou(motivo: String) -> void:
    if motivo == "terminou":
        return
    if motor_inconsistencia.esta_ativo() \
            and motor_inconsistencia.ativo_id() \
                == "gato_encarando":
        _registrar_eventos_inconsistencia(
            motor_inconsistencia.cancelar(motivo))


## T1.3: entradas da mae por comodo no dia (poll 1 Hz).
func _contar_passagem_comodo() -> void:
    if not _jogador:
        return
    var comodo := _comodo_da_pos(_jogador.global_position)
    if comodo == _comodo_anterior:
        return
    _comodo_anterior = comodo
    if comodo != "exterior":
        _passagens_comodo[comodo] = int(
            _passagens_comodo.get(comodo, 0)) + 1


## Contexto por estado + janela critica composta dos
## sinais reais (auditoria T1.2 agente B). Repeticoes
## nascem vazias: sem contador, item que exige repeticao
## nunca dispara (seguro); contadores entram no T1.3
## junto do item aprovado que os pedir.
func _contexto_inconsistencia() -> Dictionary:
    var motivo := ""
    if estado != "dia":
        motivo = "estado_" + estado
    elif _main._diretor and _main._diretor.rodando():
        motivo = "cutscene"
    elif not _canal.is_empty():
        motivo = "canal"
    elif not _telefone.is_empty():
        motivo = "telefone"
    elif not _escolha.is_empty():
        motivo = "escolha"
    elif _main._visita and _main._visita.ativo():
        motivo = "visita"
    elif favor_vizinha.estado in ["pedido_na_porta",
            "retribuicao_na_porta"]:
        motivo = "favor_na_porta"
    elif _colo:
        motivo = "colo"
    elif degrau_demanda_filho() >= 2:
        motivo = "demanda_filho"
    elif _pesadelo_ativo:
        motivo = "pesadelo"
    elif _soneca_ativa:
        motivo = "soneca"
    elif _urgente_estado in ["ligando", "escolha",
            "aceita", "aberta"]:
        motivo = "urgente"
    elif _respiro_t > 0.0:
        motivo = "respiro"
    elif _main._pedidos and (_main._pedidos.estado() \
            != "casa" or _main._pedidos.ocupado()):
        motivo = "mercado"
    elif _main._rotina and _main._rotina.esta_cozinhando():
        motivo = "cozinhando"
    elif _motivo_mae_ocupada_logica() != "":
        motivo = "mae_ocupada"
    elif not _main._fase_a.tigela_gato_cheia():
        motivo = "tigela_vazia"  # T1.3: nao ler como pedido
    elif not motor_inconsistencia.esta_ativo() and _gato \
            and not _gato.pode_encarar():
        # so com motor inativo: ativo, pode_encarar() e
        # false porque ele esta encarando (auto-cancelaria)
        motivo = "gato_indisponivel"
    return {
        "dia": dia,
        "hora_min": hora_min,
        "estresse": float(mae.get("estresse", 0.0)),
        "energia": float(mae.get("energia", 100.0)),
        "tempo_ativo_campanha_s": _tempo_ativo_campanha_s,
        "bloqueado": motivo != "",
        "motivo_bloqueio": motivo,
        "repeticoes": {"passagem_comodo": int(
            _passagens_comodo.get(_comodo_anterior, 0))}}


# ---------- divida / organizacao (D4) ----------

## Comodo REAL da posicao (mesma planta do _comodo_atual).
func _comodo_da_pos(pos: Vector3) -> String:
    var x := pos.x
    var y := -pos.z
    if x < 0.0 or x > 10.0 or y < 0.0 or y > 6.0:
        return "exterior"
    if x < 4.5:
        return "cozinha" if y > 3.6 else "sala"
    if x < 5.5:
        return "corredor"
    if y < 3.2:
        return "banheiro" if x < 7.5 else "escritório"
    return "quarto"


func _criar_divida(tipo: String, rotulo: String, comodo: String,
        pos: Vector3, cor: Color, tamanho: Vector3) -> Dictionary:
    # comodo real manda, nao o rotulo de quem chamou
    comodo = _comodo_da_pos(pos)
    # dedupe: mesma divida no mesmo comodo acumula no item
    # existente (estresse sobe) em vez de empilhar placeholder
    for d in dividas:
        if d["tipo"] == tipo and d["comodo"] == comodo:
            mae["estresse"] = clampf(
                mae.get("estresse", 20.0) + 2.0, 0.0, 100.0)
            _main._avisar("Acumulou: %s (%s) — T resolve"
                % [rotulo, comodo])
            return d
    if dividas.size() >= MAX_DIVIDAS:
        mae["estresse"] = clampf(
            mae.get("estresse", 20.0) + 3.0, 0.0, 100.0)
        _main._avisar("Casa no limite de bagunça — resolve "
            + "alguma dívida (T) antes de acumular mais")
        return {}
    _divida_seq += 1
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    var mat := StandardMaterial3D.new()
    mat.albedo_color = cor
    mat.roughness = 0.85
    no.material_override = mat
    no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    no.rotation.y = _rng.randf_range(0.0, TAU)
    _divida_raiz.add_child(no)
    # Ajuste 1: divida nao ganha texto flutuando; o objeto
    # no chao + prompt T/celular dizem o que resolver.
    var d := {"id": "divida_%d" % _divida_seq, "tipo": tipo,
        "rotulo": rotulo, "comodo": comodo, "pos": pos,
        "origem": comodo, "estado": "pendente", "no": no}
    dividas.append(d)
    return d


func divida_por_comodo() -> Dictionary:
    var conta := {}
    for d in dividas:
        conta[d["comodo"]] = int(conta.get(d["comodo"], 0)) + 1
    var pratos := _pratos_sujos_na_pia()
    if pratos > 0:
        conta["cozinha"] = int(conta.get("cozinha", 0)) + pratos
    if not _main._fase_a.tigela_gato_cheia():
        # K11: tigela vazia e divida do corredor, nao da cozinha
        conta["corredor"] = int(conta.get("corredor", 0)) + 1
    if _main._casa and _main._casa.has_method(
            "sujeira_por_comodo"):
        for comodo in _main._casa.sujeira_por_comodo():
            conta[comodo] = int(conta.get(comodo, 0)) \
                + int(_main._casa.sujeira_por_comodo()[comodo])
    return conta


func organizacao() -> float:
    var peso := dividas.size() * 9.0 \
        + _pratos_sujos_na_pia() * 7.0
    if not _main._fase_a.tigela_gato_cheia():
        peso += 5.0
    if gato_nec.get("caixa", 0.0) > 75.0:
        peso += 6.0
    if _gato_lixo_quebra:
        peso += _gato_lixo_quebra.peso_organizacao()
    if _main._casa and _main._casa.has_method(
            "peso_organizacao"):
        # vassoura de volta: mancha no chao pesa ate varrer
        peso += _main._casa.peso_organizacao()
    return clampf(100.0 - peso, 0.0, 100.0)


## Louca da rotina que lava na pia (a do armario: pratos,
## copos e talheres da mae/filho + a panela guardada suja).
const LOUCA_ROTINA := ["prato_mae", "prato_filho", "copo_mae",
    "copo_filho", "talher_mae", "talher_filho",
    "xicara_mae", "xicara_filho"]


## Correcao 2026-12-27 (Lukas: "nao consigo lavar os pratos
## que estavam no armario"): a contagem antiga so aceitava
## prato com estado "sujo" -- prato do armario posto na pia
## limpo/servido, copo e talher NUNCA contavam, entao o T na
## pia virava "beber agua" e nao lavava nada. Regra coerente
## com a dos utensilios: louca na pia = pra lavar, qualquer
## que seja o estado (sujo, servido ou limpo).
func _louca_na_pia() -> Array:
    var ids: Array = []
    if _main._rotina:
        for id in LOUCA_ROTINA:
            if _main._rotina.tem_item(id) \
                    and _main._rotina.local_item(id) == "pia":
                ids.append(id)
        if _main._rotina.tem_item("panela_guardada") \
                and _main._rotina.local_item(
                    "panela_guardada") == "pia" \
                and bool(_main._rotina.item(
                    "panela_guardada").get("suja", false)):
            ids.append("panela_guardada")
    return ids


func _pratos_sujos_na_pia() -> int:
    var n := _louca_na_pia().size()
    if _main._cozinha:
        # utensilio na pia = sujo pra lavar (conjunto antigo da
        # mesa saiu em 2026-12-27; a regra fica p/ save velho)
        for id in _main._cozinha.ids_utensilios():
            if _main._cozinha.superficie_utensilio(id) \
                    == "pia":
                n += 1
    return n


## Lava SO o que contou como sujo na pia; a contagem cai
## (louca da rotina vira "limpo" e sai p/ o escorredor da
## bancada -- dali pega e guarda no armario; utensilio idem).
func _lavar_pratos() -> int:
    var lavados := 0
    if _main._rotina:
        for id in _louca_na_pia():
            if _main._rotina.marcar_lavado(id):
                lavados += 1
    if _main._cozinha:
        for id in _main._cozinha.ids_utensilios():
            if _main._cozinha.superficie_utensilio(id) \
                    == "pia" \
                    and _main._cozinha \
                        .marcar_utensilio_lavado(id):
                lavados += 1
    if lavados > 0 and _utensilios_destruicao:
        for id_louca in ["prato_mae", "prato_filho",
                "copo_mae", "copo_filho", "xicara_mae",
                "xicara_filho", "talher_mae",
                "talher_filho", "panela_guardada"]:
            _utensilios_destruicao.registrar_limpeza(
                id_louca)
    if lavados > 0:
        _registrar_feito("lavou os pratos da pia")
        if mae.has("estresse"):  # dia pode nao ter comecado
            mae["estresse"] = clampf(mae["estresse"]
                - minf(6.0, lavados * 2.0), 0.0, 100.0)
    return lavados


# ---------- expectativas (D5) ----------

func _gerar_expectativas() -> void:
    expectativas.clear()
    var base := [
        {"id": "cafe_filho", "dono": "filho", "prazo": 450.0,
            "texto": "Café da manhã do filho antes do trabalho",
            "custo": "demanda escala no trabalho"},
        {"id": "bloco_manha", "dono": "trabalho", "prazo": 720.0,
            "texto": "Entregar o trabalho da manhã (6 tarefas)",
            "custo": "cobrança no telefone amanhã"},
        {"id": "tempo_pra_mim", "dono": "ela mesma",
            "prazo": 1290.0,
            "texto": "Um tempo pra mim hoje (sentar/descansar)",
            "custo": "amanhã acorda com menos energia"}]
    if dia >= 2:
        base.insert(1, {"id": "apresentavel", "dono": "sociedade",
            "prazo": 600.0,
            "texto": "Estar apresentável às 10:00 (beleza ≥ 65)",
            "custo": "estresse ao atender"})
        base.insert(3, {"id": "bloco_tarde", "dono": "trabalho",
            "prazo": 1050.0,
            "texto": "Trabalho da tarde (12 tarefas no dia)",
            "custo": "entrega menor / cobrança"})
    if dia >= 3:
        base.insert(2, {"id": "casa_visita", "dono": "visita",
            "prazo": 900.0,
            "texto": "Casa apresentável p/ visita das 15:00 "
                + "(organização ≥ 85)",
            "custo": "estresse e beleza ao atender"})
    # K8: domingo sem bloco de trabalho, sabado sem bloco
    # da tarde (pracinha); sabado ganha convite leve
    var suprimidos: Array = \
        semana_rotina.ids_trabalho_suprimidos(dia)
    for e in base:
        if String(e["id"]) in suprimidos:
            # garantia de renda: bloco da manha entra
            # mesmo suprimido no dia garantido
            if not (String(e["id"]) == "bloco_manha"
                    and dia == _renda_garantida_dia):
                continue
        e["estado"] = "pendente"
        expectativas.append(e)
    for e in semana_rotina.expectativas_extras(dia):
        e["estado"] = "pendente"
        expectativas.append(e)
    # cobrancas de ontem viram expectativa cumprivel, com
    # dono e sem duplicar id (dedupe na origem e aqui)
    var vistos := {}
    for e in expectativas:
        vistos[String(e["id"])] = true
    for c in cobrancas_amanha:
        var cid := "cobranca_" + String(c["id"])
        if vistos.has(cid):
            continue
        vistos[cid] = true
        expectativas.insert(0, {"id": cid,
            "dono": String(c.get("dono", "cobrança")),
            "prazo": float(c.get("prazo", 600.0)),
            "texto": String(c["texto"]),
            "custo": String(c.get("custo", "cobra de novo")),
            "estado": "pendente",
            "resolve_com": String(c.get("resolve_com", "")),
            "valor": int(c.get("valor", 0))})
    cobrancas_amanha.clear()


## Registra cobranca p/ amanha com dedupe por id: a mesma
## cobranca nunca empilha (saldo negativo cobra uma vez ate
## resolver; expectativa perdida idem).
## Prazo de fim de dia (21:30) das cobrancas de retorno:
## nunca expiram as 10:00 sem a ligacao certa ter tocado.
const PRAZO_COBRANCA_RETORNO := 1290.0
const IDS_COBRANCA_RETORNO := ["telefone", "entrega",
    "trabalho_telefone", "visita_ignorada"]


func _registrar_cobranca(id: String, texto: String,
        dono: String, resolve_com := "", valor := 0,
        prazo := 600.0) -> void:
    if id in IDS_COBRANCA_RETORNO:
        prazo = maxf(prazo, PRAZO_COBRANCA_RETORNO)
    for c in cobrancas_amanha:
        if String(c["id"]) == id:
            return
    for e in expectativas:
        if String(e["id"]) == "cobranca_" + id \
                and e["estado"] == "pendente":
            return  # ja e a expectativa de hoje
    cobrancas_amanha.append({"id": id, "texto": texto,
        "dono": dono, "resolve_com": resolve_com,
        "valor": valor, "prazo": prazo,
        "custo": "cobra de novo amanhã"})


## Condicao que cumpre uma cobranca (pagar/resolver de
## verdade, nao sumir): mesma moeda da expectativa original.
func _cobranca_resolvida(e: Dictionary) -> bool:
    match String(e.get("resolve_com", "")):
        "cafe_filho":
            return "filho comeu" in feito_dia
        "bloco_manha":
            return tarefas_dia >= 6
        "bloco_tarde":
            return tarefas_dia >= 12
        "tempo_pra_mim":
            return descanso_real >= 45.0
        "apresentavel":
            # nasce com beleza 55: limiar 65 exige acao
            # (roupa/banho/torneira), nao nasce cumprido
            return mae["beleza"] >= 65.0
        "casa_visita":
            # nasce org. ~77 (dividas do dia 1): 85 exige
            # arrumar de verdade, nao nasce cumprido
            return organizacao() >= 85.0
        "saldo_negativo":
            return saldo >= 0
        "conta_casa":  # K32: pagou = nao esta mais atrasada
            return not bool(conta_estado()["atrasada"])
        _:
            # telefone/entrega/trabalho_telefone/
            # visita_ignorada: so resolve por acao (atender
            # a ligacao/visita garantida ou retorno direto
            # no T) -- nunca sozinho, nunca impossivel
            return false


## Pagar/resolver limpa cobranca E expectativa juntas.
func _resolver_cobranca(id: String, como: String) -> void:
    cobrancas_amanha = cobrancas_amanha.filter(
        func(c): return String(c["id"]) != id)
    if id == "saldo_negativo":
        _cobranca_saldo_ativa = false
    for e in expectativas:
        if String(e["id"]) == "cobranca_" + id \
                and e["estado"] == "pendente":
            _cumprir(e, como)


func expectativas_visiveis() -> Array:
    var pendentes: Array = []
    for e in expectativas:
        if e["estado"] == "pendente":
            pendentes.append(e)
    pendentes.sort_custom(func(a, b):
        return float(a["prazo"]) < float(b["prazo"]))
    return pendentes.slice(0, 3)


func _cumprir(e: Dictionary, recompensa: String) -> void:
    if e["estado"] != "pendente":
        return
    e["estado"] = "cumprida"
    _registrar_feito(String(e["texto"]))
    mae["estresse"] = clampf(mae["estresse"] - 7.0, 0.0, 100.0)
    _main._avisar("Expectativa cumprida: %s — %s"
        % [e["texto"], recompensa])


## Nao cumprir cobra de verdade (sem derrota): estresse,
## cobranca cumprivel amanha e custo especifico -- tempo
## pra mim perdido = energia menor amanha (Biblia 8).
func _perder_expectativa(e: Dictionary) -> void:
    if e["estado"] != "pendente":
        return
    e["estado"] = "perdida"
    var id := String(e["id"])
    if id == "pracinha_sabado":
        # K8: convite sem punicao -- nao vira estresse nem
        # cobranca no domingo; fica pro proximo sabado
        _main._avisar("Hoje não deu pracinha — sem "
            + "punição, fica pro próximo sábado")
        return
    mae["estresse"] = clampf(mae["estresse"] + 6.0, 0.0, 100.0)
    if id == "conta_atrasada":
        # K32: nao vira cobranca empilhada -- a expectativa
        # volta sozinha amanha enquanto o boleto nao pagar
        _main._avisar(("Não deu: a conta atrasada segue "
            + "aberta — juros +R$ %d amanhã, sem outro "
            + "boleto empilhado") % CONTA_JUROS_DIA)
        return
    if id.begins_with("cobranca_"):
        # cobra de novo, mesmo id (dedupe), sem "Resolver:"
        _registrar_cobranca(id.trim_prefix("cobranca_"),
            String(e["texto"]), String(e["dono"]),
            String(e.get("resolve_com", "")),
            int(e.get("valor", 0)), float(e["prazo"]))
    else:
        _registrar_cobranca("exp_" + id,
            "Atrasado de ontem: " + String(e["texto"]),
            String(e["dono"]), id, 0, float(e["prazo"]))
    if id == "cafe_filho" or String(e.get("resolve_com",
            "")) == "cafe_filho":
        filho_nec["fome"] = clampf(
            filho_nec["fome"] + 25.0, 0.0, 100.0)
    if id == "tempo_pra_mim" or String(e.get("resolve_com",
            "")) == "tempo_pra_mim":
        _energia_amanha_delta -= 12.0
    _main._avisar(("Não deu: %s — %s (sem tela de derrota; "
        + "vira cobrança cumprível amanhã)")
        % [e["texto"], e["custo"]])


func _checar_expectativas() -> void:
    for e in expectativas:
        if e["estado"] != "pendente":
            continue
        var id := String(e["id"])
        var cumprida := false
        var recompensa := "alívio concreto"
        if id.begins_with("cobranca_"):
            cumprida = _cobranca_resolvida(e)
            recompensa = "cobrança resolvida"
            if cumprida:
                _resolver_cobranca(
                    id.trim_prefix("cobranca_"), recompensa)
                continue
        match id:
            "cafe_filho":
                cumprida = "filho comeu" in feito_dia
                recompensa = "filho calmo durante o trabalho"
            "bloco_manha":
                cumprida = tarefas_dia >= 6
                recompensa = "dinheiro no saldo"
            "bloco_tarde":
                cumprida = tarefas_dia >= 12
                recompensa = "dinheiro no saldo"
            "tempo_pra_mim":
                cumprida = descanso_real >= 45.0
                recompensa = "energia de volta"
                if cumprida:
                    mae["energia"] = clampf(
                        mae["energia"] + 8.0, 0.0, 100.0)
            "apresentavel":
                cumprida = hora_min >= 600.0 \
                    and mae["beleza"] >= 65.0
                recompensa = "pelo menos apresentável"
            "casa_visita":
                cumprida = hora_min >= 900.0 \
                    and organizacao() >= 85.0
            "pracinha_sabado":  # K8: saiu com o filho
                cumprida = "saiu pra pracinha" in feito_dia
                recompensa = "tarde fora com o filho"
            "conta_atrasada":  # K32: pagar pelo celular
                cumprida = not bool(
                    conta_estado()["atrasada"])
                recompensa = "conta paga pelo celular"
                recompensa = "visita sem vergonha da casa"
        if cumprida:
            _cumprir(e, recompensa)
        elif hora_min > float(e["prazo"]):
            _perder_expectativa(e)


# ---------- resolver nas interacoes existentes (D2) ----------

func _poll_interacoes(delta: float) -> void:
    var casa = _main._casa
    var vaso: bool = casa and casa.usando_vaso()
    if vaso and not _prev.get("vaso", false):
        if mae["banheiro"] > 25.0:
            mae["banheiro"] = 5.0
            mae["higiene"] = clampf(mae["higiene"] + 5.0,
                0.0, 100.0)
            _registrar_feito("usou o banheiro")
        else:
            # sentar no vaso sem urgencia nao rende nada
            mae["banheiro"] = minf(mae["banheiro"], 10.0)
    _prev["vaso"] = vaso
    var chuveiro: bool = casa \
        and casa.esta_ligado("banheiro_chuveiro")
    if chuveiro and _perto(POS_BOX, 1.3):
        mae["higiene"] = clampf(mae["higiene"] + delta * 6.0,
            0.0, 100.0)
        mae["beleza"] = clampf(mae["beleza"] + delta * 4.0,
            0.0, 100.0)
        # alivio de estresse do banho tem teto POR DIA (nao
        # por sessao: ligar/desligar o chuveiro nao reseta)
        # e descanso de banho teto por dia: toggle no box
        # nao vira farm de estresse/tempo pra mim
        # L7-6: so um alivio -- banho completo (escada 12)
        # nao soma com o teto do chuveiro ligado (6/dia)
        var banho_completo: bool = _banheiro != null and (
            _banheiro.rotina_atual() == "banho_mae"
            or _banheiro.banho_mae_hoje())
        if _chuveiro_alivio < 6.0 and not banho_completo:
            var alivio := minf(delta * 1.5,
                6.0 - _chuveiro_alivio)
            mae["estresse"] = clampf(
                mae["estresse"] - alivio, 0.0, 100.0)
            _chuveiro_alivio += alivio
        if _banho_descanso_dia < 20.0:
            _banho_descanso_dia += delta
            descanso_real += delta * 0.5
    # desligar o chuveiro NAO reseta o teto de alivio do
    # dia (_chuveiro_alivio so zera em _comecar_dia)
    var torneira: bool = casa \
        and casa.esta_ligado("banheiro_torneira")
    if torneira and not _prev.get("torneira", false) \
            and _perto(POS_PIA_BANHEIRO, 1.6):
        # lavar o rosto: upgrade temporario, com cooldown --
        # abrir/fechar a torneira nao rende por borda
        if _cooldown_pronto("torneira", 120.0):
            mae["higiene"] = clampf(mae["higiene"] + 12.0,
                0.0, 100.0)
            mae["beleza"] = clampf(mae["beleza"] + 8.0,
                0.0, 100.0)
            mae["energia"] = clampf(mae["energia"] + 5.0,
                0.0, 100.0)
            _main._avisar("Rosto lavado — acorda um pouco")
        else:
            _main._avisar("Rosto já lavado — sem ganho de novo "
                + "tão cedo")
    _prev["torneira"] = torneira
    # Ajuste 4: cafe so paga ao BEBER (E/T com o copo
    # pronto na mao incrementa a sequencia); preparar,
    # esquentar e ficar pronto no micro nao pagam nada
    if int(_main._cafe_concluido_seq) != _cafe_seq_vista:
        _cafe_seq_vista = int(_main._cafe_concluido_seq)
        _terminar_cafe()
    _prev["preparando"] = _main._preparando
    # canal de acao contextual (lavar, arrumar, atender)
    if not _canal.is_empty():
        # K36: o tempo dela e o primeiro que o dia rouba —
        # crise do filho/telefone corta o canal no meio
        if String(_canal.get("tipo", "")) == "tempo_dela" \
                and _onda2 and _onda2.canal_roubado():
            _canal.clear()
    if not _canal.is_empty():
        var dist: float = _jogador.global_position.distance_to(
            _canal["pos"])
        if dist > 1.2 or _motivo_mae_ocupada_logica() != "" \
                or _main._sentado_em != "":
            _main._avisar("Interrompeu: %s ficou pra depois"
                % _canal["rotulo"])
            _canal.clear()
        else:
            _canal["restante"] = float(_canal["restante"]) - delta
            if float(_canal["restante"]) <= 0.0:
                var c: Dictionary = _canal.duplicate()
                _canal.clear()
                _concluir_canal(c)
    # colo acompanha o corpo dela, ocupa as maos, anda devagar
    if _colo:
        _colo_t += delta
        # beneficio AO LONGO do colo, nao na pegada: pegar/
        # soltar repetido nao acalma nada
        filho_nec["atencao"] = clampf(
            filho_nec["atencao"] - delta * 2.2, 0.0, 100.0)
        filho_nec["tedio"] = clampf(
            filho_nec["tedio"] - delta * 1.4, 0.0, 100.0)
        filho_nec["sono"] = clampf(
            filho_nec["sono"] - delta * 0.6, 0.0, 100.0)
        # K17: colo e atencao dada (teto/dia anti-farm)
        if _atencao_colo_dia < 30.0:
            var ganho_colo := minf(delta * 2.2,
                30.0 - _atencao_colo_dia)
            _atencao_colo_dia += ganho_colo
            registrar_atencao_filho(ganho_colo, "colo")
        if _colo_t >= 8.0 and not _prev.get("colo_devolveu",
                false):
            _prev["colo_devolveu"] = true
            _devolucao_filho("bem")
        var frente := _frente_corpo_mae()
        # encostado no tronco dela, quadril na cintura dela
        # (era 0,42/+0,62: vao entre corpos, flutuando alto
        # com as maos dela atras dele -- veredito depois2)
        # Ancora na posicao RENDERIZADA (interpolada, a do
        # modelo), nao na fisica: senao ele oscila ate
        # 2,7 cm contra o corpo desenhado dela (camera
        # interpolada, integracao 2026-12-28).
        _filho.global_position = _jogador.posicao_renderizada() \
            + frente * PoseBracos.COLO_DISTANCIA \
            + Vector3(0.0, PoseBracos.COLO_ALTURA, 0.0)
        # de frente p/ ela, acompanhando o giro do modelo
        _filho.definir_yaw(atan2(-frente.x, -frente.z) + PI)
        if _colo_t > _colo_limite \
                and not _prev.get("colo_pediu", false):
            _prev["colo_pediu"] = true
            _filho.set_expressao(&"manhoso")
            _main._avisar("Ele quer descer — T põe no chão "
                + "(segurar além cobra estresse)")
        if _colo_t > _colo_limite:
            mae["estresse"] = clampf(
                mae["estresse"] + delta * 0.4, 0.0, 100.0)
    if _filho_rindo_t > 0.0:
        _filho_rindo_t -= delta
        if _filho_rindo_t <= 0.0:
            _filho_expressao_chave = ""
    if _filho_reacao_t > 0.0:
        _filho_reacao_t -= delta
        if _filho_reacao_t <= 0.0:
            _filho_expressao_chave = ""
    _poll_pesadelo(delta)
    if _objeto_filho_t > 0.0:
        _objeto_filho_t -= delta
        if _objeto_no:
            # K4: brinquedo real na mao dele dispensa o cubo
            var brinq = _main._fase_a.brinquedos_roupa() \
                if _main._fase_a else null
            _objeto_no.visible = not (brinq
                and brinq.objeto_b_real())
            _objeto_no.global_position = \
                _filho.global_position + Vector3(0.0, 0.75, 0.0)
        if _objeto_filho_t <= 0.0:
            if _objeto_no:
                _objeto_no.visible = false
            var pos: Vector3 = _filho.global_position
            pos.y = 0.06
            _criar_divida("brinquedo",
                "brinquedo largado no chão", "sala", pos,
                Color(0.35, 0.78, 0.42), Vector3(0.26, 0.12, 0.26))
            _main._avisar("O objeto virou bagunça no chão "
                + "(dívida da sala)")


# ---------- K37 cafe / K35 ritual de fechar a casa ----------

## Cafe segurando o cansaco neste bloco (2h de jogo)?
func cafe_segurando() -> bool:
    return _cafe_dia > 0 and hora_min < _cafe_segura_ate_min


## Cobranca do cafe no sono da noite: energia a menos amanha.
## Primeiro cafe cobra 4, repetido +2 cada, cafe depois das
## 17:00 +4; teto 12. Sem cafe, zero (bocejo mais cedo e o
## preco do outro lado). Sem sistema de cafeina/remedio.
func cobranca_cafe_noite() -> float:
    if _cafe_dia <= 0:
        return 0.0
    var cobranca := 4.0 + 2.0 * float(_cafe_dia - 1)
    if _cafe_ultimo_min >= 1020.0:  # cafe depois das 17:00
        cobranca += 4.0
    return minf(cobranca, 12.0)


## Bocejo legivel no corpo: sem cafe segurando, chega com
## energia < 55; com cafe, so < 35. No maximo 1 a cada 90 min
## de jogo, rosto exausto + gesto existente, sem punir.
func _checar_bocejo() -> void:
    if estado != "dia" or _main._deitada_em != "" \
            or _main._sentado_em != "" \
            or hora_min < _proximo_bocejo_min:
        return
    var limiar := 35.0 if cafe_segurando() else 55.0
    if float(mae.get("energia", 100.0)) >= limiar:
        return
    _bocejos_dia += 1
    _proximo_bocejo_min = hora_min + 90.0
    _bocejo_t = 2.5
    _expressao_mae_chave = ""
    if _canal.is_empty() and _telefone.is_empty() \
            and _escolha.is_empty() and not _trabalhando() \
            and _main._mae_livre_para_acao():
        _jogador.tocar_animacao(&"bocejo")
    _main._avisar("Bocejo — o café segurou até aqui"
        if _cafe_dia > 0 else
        "Bocejo — sem café, o cansaço chegou mais cedo")


func _porta_entrada_aberta() -> bool:
    var portas = _main.get("_portas")
    if portas is Dictionary and portas.has("entrada"):
        return bool(portas["entrada"].get("aberta", false))
    return false


## Checklist diegetico de fechar a casa, lido do estado real:
## porta trancada (T junto dela), luzes apagadas (interruptor
## de cada comodo), gato dentro de casa, filho na cama
## (dormindo). Sem tela nova, sem assalto/invasao.
func ritual_fechar_casa() -> Dictionary:
    var nomes := {"sala": "sala", "cozinha": "cozinha",
        "corredor": "corredor", "banheiro": "banheiro",
        "quarto_principal": "quarto principal",
        "quarto_2": "quarto 2"}
    var luzes_acesas: Array = []
    var estado_luzes = _main.get("_luz_acesa")
    if estado_luzes is Dictionary:
        for comodo in estado_luzes:
            if bool(estado_luzes[comodo]):
                luzes_acesas.append(String(
                    nomes.get(comodo, comodo)))
    var pos_gato: Vector3 = _gato.global_position
    var gato_dentro: bool = pos_gato.x >= 0.0 \
        and pos_gato.x <= 10.0 and pos_gato.z >= -6.0 \
        and pos_gato.z <= 0.0
    var r := {
        "porta": _porta_trancada
            and not _porta_entrada_aberta(),
        "luzes": luzes_acesas.is_empty(),
        "luzes_acesas": luzes_acesas,
        "gato": gato_dentro,
        "filho": _filho.esta_dormindo()}
    var faltam: Array = []
    if not r["porta"]:
        faltam.append("trancar a porta")
    if not r["luzes"]:
        faltam.append("apagar luz (%s)"
            % ", ".join(luzes_acesas))
    if not r["gato"]:
        faltam.append("gato pra dentro")
    if not r["filho"]:
        faltam.append("filho na cama")
    r["faltam"] = faltam
    r["completo"] = faltam.is_empty()
    return r


func _texto_ritual(r: Dictionary) -> String:
    var marca := func(ok: bool) -> String:
        return "✓" if ok else "✗"
    var texto := ("Fechar a casa: porta trancada %s · "
        + "luzes apagadas %s · gato dentro %s · "
        + "filho na cama %s") % [marca.call(r["porta"]),
        marca.call(r["luzes"]), marca.call(r["gato"]),
        marca.call(r["filho"])]
    if r["completo"]:
        texto += " — casa fechada, ela dorme mais leve"
    else:
        texto += " — faltou: %s" % ", ".join(r["faltam"])
    if not (r["luzes_acesas"] as Array).is_empty():
        # K32: cada luz acesa ao fechar soma no boleto
        texto += (" (luz acesa anotada pra conta: "
            + "+R$ %d por luz, teto R$ %d/ciclo)") % [
            CONTA_LUZ_POR_LUZ, CONTA_LUZ_TETO]
    return texto


func _texto_cafe_leitura() -> String:
    var cobranca := cobranca_cafe_noite()
    if _cafe_dia > 0:
        return ("Café: segurou o cansaço no trabalho e cobra "
            + "no sono (-%d de energia amanhã)") % int(cobranca)
    return ("Sem café: o bocejo chegou mais cedo "
        + "(%d bocejo(s) hoje), sono sem cobrança") \
        % _bocejos_dia


# ---------- K32: conta da casa pelo celular ----------

## Campanha nova (e foto): primeiro boleto chega dia 4 e
## vence dia 7, luz zerada, nenhum aviso dado.
func _reiniciar_conta() -> void:
    _conta_chegada_dia = CONTA_PRIMEIRA_CHEGADA
    _conta_vencimento_dia = CONTA_PRIMEIRO_VENCIMENTO
    _conta_luz_acumulada = 0
    _conta_ultima_paga_dia = -1
    _conta_ultima_paga_total = 0
    _conta_aviso_chegada_venc = -1
    _conta_aviso_vencimento_venc = -1
    _conta_aviso_atraso_dia = -1
    _conta_aviso_manha = ""


## Contrato com o botao do celular (HUD nova): estado
## completo do boleto atual (ou do proximo, se ainda nao
## chegou -- total entao e o previsto, pode_pagar falso).
## Total = base 500 + luz do ciclo + multa + juros.
func conta_estado() -> Dictionary:
    var ativa := dia >= _conta_chegada_dia
    var dias_atraso := maxi(0, dia - _conta_vencimento_dia) \
        if ativa else 0
    var atrasada := ativa and dias_atraso > 0
    var luz := clampi(_conta_luz_acumulada, 0, CONTA_LUZ_TETO)
    var multa := CONTA_MULTA if atrasada else 0
    var juros := CONTA_JUROS_DIA * dias_atraso
    var total := CONTA_BASE + luz + multa + juros
    var pode_pagar := ativa and saldo >= total
    var texto_curto := ""
    var texto := ""
    if atrasada:
        texto_curto = ("⚠ Conta da casa ATRASADA: R$ %d · "
            + "venceu dia %d (%d dia(s) de atraso)") % [
            total, _conta_vencimento_dia, dias_atraso]
        texto = ("Conta da casa ATRASADA há %d dia(s): "
            + "R$ %d (base R$ %d + luz R$ %d + multa R$ %d "
            + "+ juros R$ %d). Categorias do boleto "
            + "agregado, sem valor por categoria: %s. "
            + "Um boleto só, sem empilhar outro.") % [
            dias_atraso, total, CONTA_BASE, luz, multa,
            juros, CONTA_CATEGORIAS]
    elif ativa:
        texto_curto = "Conta da casa: R$ %d · vence dia %d" \
            % [total, _conta_vencimento_dia]
        texto = ("Conta da casa: R$ %d · vence dia %d "
            + "(base R$ %d + luz R$ %d). Categorias do "
            + "boleto agregado, sem valor por categoria: "
            + "%s.") % [total, _conta_vencimento_dia,
            CONTA_BASE, luz, CONTA_CATEGORIAS]
    else:
        texto_curto = ("Conta da casa: chega dia %d · "
            + "vence dia %d") % [_conta_chegada_dia,
            _conta_vencimento_dia]
        texto = ("Próxima conta da casa: chega dia %d e "
            + "vence dia %d (previsto R$ %d = base R$ %d "
            + "+ luz R$ %d). Categorias do boleto "
            + "agregado, sem valor por categoria: %s.") % [
            _conta_chegada_dia, _conta_vencimento_dia,
            total, CONTA_BASE, luz, CONTA_CATEGORIAS]
    if ativa and not pode_pagar:
        texto += (" Saldo R$ %d não cobre — trabalhar e "
            + "voltar; sem saldo negativo por aqui.") % saldo
    elif ativa:
        texto += " Pagar pelo celular quando der."
    return {"ativa": ativa, "atrasada": atrasada,
        "total": total, "base": CONTA_BASE, "luz": luz,
        "multa": multa, "juros": juros,
        "chegada_dia": _conta_chegada_dia,
        "vencimento_dia": _conta_vencimento_dia,
        "dias_atraso": dias_atraso,
        "pode_pagar": pode_pagar,
        "texto": texto, "texto_curto": texto_curto}


## Um toque no celular: paga se o boleto ja chegou e o
## saldo cobre; recusa legivel sem deixar saldo negativo.
## Apos pagar, o proximo vencimento e o proximo da grade
## semanal (7, 14, 21...) depois do dia atual E depois do
## vencimento pago (pagar cedo nao recria o mesmo boleto);
## a luz zera e a de hoje a noite ja conta pro proximo.
func pagar_conta_celular() -> Dictionary:
    var e := conta_estado()
    var total := int(e["total"])
    if not bool(e["ativa"]):
        var motivo := ("A conta ainda não chegou — chega "
            + "dia %d e vence dia %d.") % [
            int(e["chegada_dia"]), int(e["vencimento_dia"])]
        if _main:
            _main._avisar(motivo)
        return {"ok": false, "motivo": motivo,
            "total": total, "saldo": saldo}
    if saldo < total:
        var motivo := ("Saldo insuficiente: faltam R$ %d "
            + "(saldo R$ %d, conta R$ %d). Trabalhar e "
            + "voltar — sem saldo negativo.") % [
            total - saldo, saldo, total]
        if _main:
            _main._avisar(motivo)
        return {"ok": false, "motivo": motivo,
            "total": total, "saldo": saldo}
    saldo -= total
    _conta_ultima_paga_dia = dia
    _conta_ultima_paga_total = total
    _conta_luz_acumulada = 0
    _conta_vencimento_dia = _proximo_vencimento_conta(
        maxi(dia, int(e["vencimento_dia"])))
    _conta_chegada_dia = _conta_vencimento_dia \
        - CONTA_ANTECEDENCIA_DIAS
    # expectativa do atraso cumpre junto (mesma moeda)
    for exp in expectativas:
        if String(exp.get("id", "")) == "conta_atrasada" \
                and String(exp.get("estado", "")) \
                == "pendente" and mae.has("estresse"):
            _cumprir(exp, "conta paga pelo celular")
    _registrar_feito(
        "pagou a conta da casa (R$ %d) pelo celular" % total)
    var motivo := ("Conta da casa paga: R$ %d · saldo "
        + "R$ %d · próxima vence dia %d") % [
        total, saldo, _conta_vencimento_dia]
    if _main:
        _main._avisar(motivo)
    _atualizar_celular(true)
    return {"ok": true, "motivo": motivo,
        "total": total, "saldo": saldo}


## Proximo dia da grade semanal (7, 14, 21...) estritamente
## depois de `depois_de`.
func _proximo_vencimento_conta(depois_de: int) -> int:
    var venc := CONTA_PRIMEIRO_VENCIMENTO
    while venc <= depois_de:
        venc += CONTA_CICLO_DIAS
    return venc


## Assinatura barata p/ o celular/HUD saber se a conta
## mudou sem comparar texto inteiro.
func conta_assinatura() -> String:
    var e := conta_estado()
    return "conta:%d:%d:%d:%d:%d:%d:%d:%d:%d" % [
        1 if bool(e["ativa"]) else 0,
        1 if bool(e["atrasada"]) else 0,
        int(e["total"]), int(e["luz"]), int(e["multa"]),
        int(e["juros"]), int(e["chegada_dia"]),
        int(e["vencimento_dia"]),
        1 if bool(e["pode_pagar"]) else 0]


## Publico p/ a HUD nova: forca o refresh do celular ja
## (ex.: logo depois de pagar pelo botao).
func atualizar_celular_agora() -> void:
    _atualizar_celular(true)


## Manha: aviso unico de chegada, de vencimento e de
## atraso (atraso avisa 1x por dia, sem spam) + expectativa
## enquanto atrasada. Retorna o aviso p/ quem chama juntar
## ao aviso de acordar. Dia do vencimento inteiro e
## pagavel: atraso so comeca no dia seguinte.
func _conta_ao_comecar_dia() -> String:
    var e := conta_estado()
    if not bool(e["ativa"]):
        return ""
    if bool(e["atrasada"]):
        _garantir_expectativa_conta()
        if _conta_aviso_atraso_dia == dia:
            return ""
        _conta_aviso_atraso_dia = dia
        return ("Conta da casa ATRASADA há %d dia(s): "
            + "R$ %d pelo celular (multa R$ %d + juros "
            + "R$ %d) — um boleto só, sem empilhar") % [
            int(e["dias_atraso"]), int(e["total"]),
            int(e["multa"]), int(e["juros"])]
    if dia == _conta_vencimento_dia:
        _conta_aviso_chegada_venc = _conta_vencimento_dia
        if _conta_aviso_vencimento_venc \
                == _conta_vencimento_dia:
            return ""
        _conta_aviso_vencimento_venc = _conta_vencimento_dia
        return ("Hoje vence a conta da casa: R$ %d — "
            + "pagar pelo celular; amanhã entram multa "
            + "e juros") % int(e["total"])
    if _conta_aviso_chegada_venc != _conta_vencimento_dia:
        _conta_aviso_chegada_venc = _conta_vencimento_dia
        return ("Chegou a conta da casa: R$ %d · vence "
            + "dia %d — pagar pelo celular quando der") % [
            int(e["total"]), _conta_vencimento_dia]
    return ""


## Expectativa cumprivel do atraso no sistema existente,
## sem duplicar: uma pendente por vez, prazo fim do dia;
## perder nao vira cobranca empilhada (ela mesma volta
## amanha enquanto nao pagar -- ver _perder_expectativa).
func _garantir_expectativa_conta() -> void:
    var e := conta_estado()
    if not bool(e["atrasada"]):
        return
    for exp in expectativas:
        if String(exp.get("id", "")) == "conta_atrasada" \
                and String(exp.get("estado", "")) \
                == "pendente":
            exp["texto"] = ("Pagar a conta da casa "
                + "atrasada (R$ %d) pelo celular") \
                % int(e["total"])
            exp["valor"] = int(e["total"])
            return
    expectativas.insert(0, {"id": "conta_atrasada",
        "dono": "conta da casa", "prazo": 1290.0,
        "texto": ("Pagar a conta da casa atrasada "
            + "(R$ %d) pelo celular") % int(e["total"]),
        "custo": "juros +R$ %d/dia" % CONTA_JUROS_DIA,
        "estado": "pendente", "resolve_com": "conta_casa",
        "valor": int(e["total"])})


## Linha da leitura do dia: paga hoje / atrasada / vencendo
## / chegando, sempre uma linha so.
func _texto_conta_leitura() -> String:
    var e := conta_estado()
    if _conta_ultima_paga_dia == dia:
        var texto := ("Conta da casa: paga hoje pelo "
            + "celular (R$ %d) · próxima %s dia %d e "
            + "vence dia %d") % [_conta_ultima_paga_total,
            "já chegou" if bool(e["ativa"]) else "chega",
            _conta_chegada_dia, _conta_vencimento_dia]
        if int(e["luz"]) > 0:
            texto += " · luz de hoje já soma R$ %d" \
                % int(e["luz"])
        return texto
    if bool(e["atrasada"]):
        return ("Conta da casa: ATRASADA há %d dia(s) — "
            + "R$ %d pelo celular (multa R$ %d + juros "
            + "R$ %d); um boleto só, sem empilhar") % [
            int(e["dias_atraso"]), int(e["total"]),
            int(e["multa"]), int(e["juros"])]
    if bool(e["ativa"]) and dia == _conta_vencimento_dia:
        return ("Conta da casa: vence hoje (R$ %d) — "
            + "pagar pelo celular; amanhã multa + juros") \
            % int(e["total"])
    if bool(e["ativa"]):
        var texto := ("Conta da casa: R$ %d · vence dia "
            + "%d (pagar pelo celular quando der)") % [
            int(e["total"]), _conta_vencimento_dia]
        if int(e["luz"]) > 0:
            texto += " · luzes ao fechar somaram R$ %d" \
                % int(e["luz"])
        return texto
    if _conta_chegada_dia == dia + 1:
        return ("Conta da casa: chega amanhã e vence "
            + "dia %d (previsto R$ %d)") % [
            _conta_vencimento_dia, int(e["total"])]
    return ("Conta da casa: próxima chega dia %d · vence "
        + "dia %d (previsto R$ %d)") % [
        _conta_chegada_dia, _conta_vencimento_dia,
        int(e["total"])]


func _terminar_cafe() -> void:
    var sono := clampf((60.0 - mae["energia"]) / 60.0, 0.0, 1.0)
    var chance := clampf(0.05 + sono * 0.35
        + clampf((mae["estresse"] - 50.0) / 50.0, 0.0, 1.0)
        * 0.30, 0.0, 0.75)
    var derramou := forcar_derramar_cafe \
        or _rng.randf() < chance
    forcar_derramar_cafe = false
    var ganho := 15.0 if mae["fome"] >= 30.0 else 7.5
    if _cafe_timer > 0.0:
        ganho *= 0.5  # cafe em cima de cafe rende metade
    # cafe repetido no dia rende cada vez menos e cobra
    # estresse crescente (tremor): 1o cheio, 2o metade,
    # 3o um quarto, 4o em diante nao rende energia
    _cafe_dia += 1
    var fator_cafe: float = [1.0, 0.5, 0.25, 0.0][
        mini(_cafe_dia - 1, 3)]
    ganho *= fator_cafe
    if _cafe_dia > 1:
        mae["estresse"] = clampf(mae["estresse"]
            + 2.0 * float(_cafe_dia - 1), 0.0, 100.0)
    if derramou:
        ganho *= 0.5
        mae["beleza"] = clampf(mae["beleza"] - 8.0, 0.0, 100.0)
        mae["higiene"] = clampf(mae["higiene"] - 6.0, 0.0, 100.0)
        _criar_divida("derramado", "café derramado na bancada",
            "cozinha", Vector3(3.22, 0.93, -4.90),
            Color(0.30, 0.18, 0.10), Vector3(0.45, 0.02, 0.35))
        _main._avisar("Derramou o café — tremor de sono/"
            + "estresse. Virou limpeza (T na bancada)")
    else:
        _main._avisar("Bebeu o café — energia +%d%s"
            % [int(ganho),
            " (metade: fome baixa)" if mae["fome"] < 30.0
                else (" (café repetido rende menos e treme)"
                    if _cafe_dia > 1 else "")])
    mae["energia"] = clampf(mae["energia"] + ganho, 0.0, 100.0)
    mae["sede"] = clampf(mae["sede"] + 20.0, 0.0, 100.0)
    mae["banheiro"] = clampf(mae["banheiro"] + 10.0, 0.0, 100.0)
    _cafe_timer = 180.0
    # K37: segura o cansaco por um bloco e cobra no sono
    _cafe_ultimo_min = hora_min
    _cafe_segura_ate_min = hora_min + CAFE_SEGURA_MIN
    _main._avisar(("Café segura o cansaço até %02d:%02d — "
        + "e cobra no sono da noite") % [
        int(_cafe_segura_ate_min) / 60,
        int(_cafe_segura_ate_min) % 60])
    _registrar_feito("tomou café")


func _ao_comer(quem: String) -> void:
    if not ativo:
        return
    if quem == "mae":
        mae["fome"] = clampf(mae["fome"] + 45.0, 0.0, 100.0)
        mae["sede"] = clampf(mae["sede"] + 10.0, 0.0, 100.0)
        mae["higiene"] = clampf(mae["higiene"] - 3.0, 0.0, 100.0)
        _registrar_feito("mãe comeu")
        if _utensilios_destruicao:
            _utensilios_destruicao.registrar_uso("prato_mae")
            _utensilios_destruicao.registrar_uso(
                "talher_mae")
        # T3.9: receita preferida comida com calma
        # registra alivio (receita do prato dela)
        var receita_id := ""
        if _main._rotina:
            var itens_rotina = _main._rotina.get("_itens")
            if itens_rotina is Dictionary \
                    and itens_rotina.has("prato_mae"):
                receita_id = String(
                    itens_rotina["prato_mae"].get(
                        "receita", ""))
        if receita_id in ["bolo_chocolate",
                "chocolate_quente"]:
            # L6-9: chocolate em po/bolo alimentam o alivio
            # de chocolate existente, sem mudar valor: repoe
            # 1 da propria receita e registra (estoque net 0)
            alivios_estresse.repor_chocolate(1, "receita")
            var alivio_choc: Dictionary = \
                alivios_estresse.registrar("chocolate", {
                    "estresse": float(mae["estresse"])})
            if bool(alivio_choc.get("ok", false)):
                mae["estresse"] = float(
                    alivio_choc["estresse_depois"])
                _main._avisar(String(alivio_choc["texto"]))
        if receita_id != "":
            var alivio_rec: Dictionary = \
                alivios_estresse.registrar("receita", {
                    "estresse": float(mae["estresse"]),
                    "receita_id": receita_id,
                    "com_calma":
                        degrau_demanda_filho() < 2})
            if bool(alivio_rec.get("ok", false)):
                mae["estresse"] = float(
                    alivio_rec["estresse_depois"])
    elif quem == "filho":
        filho_nec["fome"] = 10.0
        filho_nec["sede"] = clampf(filho_nec["sede"] - 20.0,
            0.0, 100.0)
        _registrar_feito("filho comeu")
        _devolucao_filho("bem")


## Suco bebido (sinal da rotina; servir nao paga nada).
## Mae: sede e satisfacao (sobe). Filho: sede e necessidade
## (desce). Molde do _ao_comer.
func _ao_suco_bebido(quem: String) -> void:
    if not ativo:
        return
    if quem == "mae":
        mae["sede"] = clampf(mae["sede"] + 35.0, 0.0, 100.0)
        mae["fome"] = clampf(mae["fome"] + 5.0, 0.0, 100.0)
        _registrar_feito("mãe bebeu suco")
    elif quem == "filho":
        filho_nec["sede"] = clampf(filho_nec["sede"] - 35.0,
            0.0, 100.0)
        _registrar_feito("filho bebeu suco")


func _ao_gato_comer() -> void:
    if ativo:
        gato_nec["comida"] = 95.0
        _registrar_feito("gato comeu")
        mae["estresse"] = clampf(mae["estresse"] - 2.0, 0.0, 100.0)


func _ao_casa_alternado(id: String, _ligado: bool) -> void:
    if ativo and id == "guarda_roupa_roupas":
        # trocar de roupa em loop nao rende beleza por borda
        if _cooldown_pronto("roupa", 180.0):
            mae["beleza"] = clampf(mae["beleza"] + 15.0,
                0.0, 100.0)
            mae["higiene"] = clampf(mae["higiene"] + 5.0,
                0.0, 100.0)
            _registrar_feito("trocou de roupa")
        else:
            _main._avisar("Roupa trocada de novo — sem ganho "
                + "de apresentação tão cedo")


# ---------- corpo: 3 sentidos (sono/estresse/filho) ----------

func _atualizar_corpo(delta: float) -> void:
    # K21/K22: rosto de nao/incentivo segurado uns segundos;
    # exaustao/rosto do corpo esperam (marcha atrasa junto)
    var segurando_rosto := _expressao_segurada_t > 0.0
    if segurando_rosto:
        _expressao_segurada_t -= delta
    var exaustao := clampf((75.0 - mae["energia"]) / 75.0,
        0.0, 1.0)
    if not segurando_rosto \
            and absf(_jogador.nivel_exaustao - exaustao) > 0.03 \
            and _main._deitada_em == "":
        _jogador.set_exaustao(exaustao)
    var fator := 1.0
    if _colo:
        fator *= 0.55
    if mae["banheiro"] > 80.0:
        fator *= 0.80
    if mae["energia"] < 25.0:
        fator *= 0.85
    if mae["estresse"] > 85.0:
        fator *= 0.90
    _jogador.fator_logica = fator
    # atraso de controle: olhar responde mais devagar
    var atraso := clampf((50.0 - mae["energia"]) / 50.0, 0.0, 1.0) \
        * 0.30 + clampf((mae["estresse"] - 60.0) / 40.0,
        0.0, 1.0) * 0.20
    _jogador.sensibilidade_mouse = _sensibilidade_base \
        * clampf(1.0 - atraso, 0.55, 1.0)
    # tremor + respiracao na camera (1a pessoa sente no corpo)
    var cam := _jogador.camera as Camera3D
    if cam:
        var tremor := 0.002 \
            + clampf((55.0 - mae["energia"]) / 55.0, 0.0, 1.0) \
            * 0.014 \
            + clampf((mae["estresse"] - 55.0) / 45.0, 0.0, 1.0) \
            * 0.012
        if _cafe_timer > 0.0:
            tremor *= 0.5
        cam.h_offset = sin(_tempo_real * 13.0) * tremor
        var resp: float = sin(_tempo_real * TAU
            * (0.22 + mae["estresse"] / 220.0)) \
            * 0.003 * (1.0 + mae["estresse"] / 50.0)
        cam.v_offset = cos(_tempo_real * 11.0) * tremor + resp
    # S2: coracao so dispara a partir de 80% de estresse
    if mae["estresse"] >= 80.0:
        Audio.coracao_estresse(float(mae["estresse"]))
    elif _prev.get("coracao", false):
        Audio.coracao(0.0)
    _prev["coracao"] = mae["estresse"] >= 80.0
    # rosto dela = barra diegetica
    if _bocejo_t > 0.0:
        _bocejo_t -= delta
    if _main._mae_livre_para_acao() and not segurando_rosto:
        var chave := "neutra"
        if mae["energia"] < 25.0:
            chave = "exausta"
        elif mae["estresse"] > 75.0:
            chave = "brava_contida"
        elif mae["estresse"] > 55.0 or mae["energia"] < 45.0:
            chave = "preocupada"
        elif mae["energia"] < 60.0:
            chave = "cansada"
        if _bocejo_t > 0.0:
            chave = "exausta"  # K37: bocejo le no rosto
        if chave != _expressao_mae_chave:
            _expressao_mae_chave = chave
            _jogador.set_expressao(StringName(chave))


# ---------- acoes contextuais T / Y / B ----------

func _perto(pos: Vector3, raio: float) -> bool:
    var d: Vector3 = _jogador.global_position - pos
    d.y = 0.0
    return d.length() <= raio


func no_colo() -> bool:
    return _colo


## Frente do CORPO dela (modelo), nao do yaw da camera: em
## 3a pessoa o modelo encara o movimento, entao ancorar o
## colo no yaw deixava o filho do lado (strafe) ou nas
## costas do modelo (andando p/ tras), fora dos bracos.
## Em 1a pessoa o modelo encara o olhar: mesmo resultado.
## Frente do GLB e +Z (ver player.gd _girar_modelo).
func _frente_corpo_mae() -> Vector3:
    var frente: Vector3 = _jogador.modelo \
        .global_transform.basis.z
    frente.y = 0.0
    return frente.normalized() if frente.length() > 0.01 \
        else -_jogador.global_transform.basis.z


## Prompt T = acao T sempre: mesma prioridade e guardas do
## _tecla_t (escolha > telefone > colo > filho > divida...).
## Quem liga NAO se revela antes de atender.
func _acao_contextual() -> Dictionary:
    if not _escolha.is_empty():
        return {"tipo": "escolha",
            "rotulo": String(_escolha["rotulo"])}
    if not _telefone.is_empty():
        var motivo := _motivo_mae_ocupada_logica()
        if motivo != "" and not _trabalhando():
            return {"tipo": "telefone_bloqueado",
                "rotulo": "Telefone tocando — %s" % motivo}
        if _trabalhando():
            return {"tipo": "telefone",
                "rotulo": "T — atender o telefone "
                    + "(levanta do trabalho, cobra retomada)"}
        return {"tipo": "telefone",
            "rotulo": "T — atender o telefone "
                + "(número desconhecido)"}
    if _colo:
        return {"tipo": "soltar_colo",
            "rotulo": "T — pôr o filho no chão"}
    var retorno := _cobranca_retorno_pendente()
    if not retorno.is_empty():
        return retorno
    # Ajuste 4: copo com cafe pronto na mao = T bebe em
    # qualquer lugar (E tambem bebe; prompt da rotina).
    # Filho no colo/telefone/escolha seguem na frente.
    if _main._rotina and _main._rotina.copo_pronto_na_mao():
        return {"tipo": "beber_cafe",
            "rotulo": "T — beber o café pronto"}
    # Caixa do gato colada nela manda no T: as ancoras do
    # banheiro se cruzam (cesta a 1,29 m da caixa, box a
    # 1,30 m, quebra do chuveiro a 1,31 m) e o ritual/a
    # quebra sequestravam o limpar a caixa de quem estava
    # em cima dela. Perto da cesta/box/quebra ela esta a
    # >0,95 m da caixa, entao a acao de la continua valendo;
    # o raio largo (1,5 m) segue no fim da fila, sem disputa.
    if _caixa_gato_no and _perto(
            _caixa_gato_no.global_position, 0.95) \
            and float(gato_nec.get("caixa", 0.0)) > 45.0 \
            and not (_perto(_filho.global_position, 1.7)
                and not _filho.esta_dormindo()
                and degrau_demanda_filho() >= 2):
        return {"tipo": "caixa_gato",
            "rotulo": "T — limpar a caixa do gato"}
    # K34/K39: lixo/quebra acionavel e acao DE LUGAR urgente
    # (a cesta vazia do K33 e so info e sequestraria o
    # consertar a torneira no banheiro inteiro); info do
    # lixo nao sequestra, e filho em demanda urgente manda
    if _gato_lixo_quebra and not (
            _perto(_filho.global_position, 1.7)
            and not _filho.esta_dormindo()
            and degrau_demanda_filho() >= 2):
        var lixo_urgente: Dictionary = \
            _gato_lixo_quebra.acao_perto()
        if not lixo_urgente.is_empty() and String(
                lixo_urgente.get("tipo", "")) != "info":
            return lixo_urgente
        # K39: na porta, chamar o faz-tudo vence o hobby
        # (cantar perto do sofa sequestraria o interfone);
        # mas a noite, com a porta ainda destrancada, quem
        # manda e o ritual K35 (trancar, mais abaixo) --
        # depois de trancar o interfone volta a valer
        var faztudo_porta: Dictionary = \
            _gato_lixo_quebra.acao_longe()
        if not faztudo_porta.is_empty() and not (
                hora_min >= HORA_RITUAL
                and not _porta_trancada
                and not _porta_entrada_aberta()):
            return faztudo_porta
    # K24/K18/K33: ritual da noite e cesta sao acoes DE
    # LUGAR (box/pia/cama/cesta) -- filho por perto
    # sequestraria o T p/ colo e o banho/historia nunca
    # aconteceriam; telefone/escolha/retorno seguem antes
    # Lista 7: banheiro passo a passo e a mesma acao de
    # lugar do ritual (box/pia/armario), agora por passos;
    # historia/cesta do K24/K33 seguem logo abaixo
    if _banheiro:
        var banheiro_acao: Dictionary = \
            _banheiro.acao_banheiro()
        if not banheiro_acao.is_empty():
            return banheiro_acao
    if _ritual_noite:
        var ritual: Dictionary = _ritual_noite.acao_ritual()
        if not ritual.is_empty():
            return ritual
    # K19: armario/cabeceira tambem sao acao DE LUGAR —
    # depois do ritual (historia manda perto da cama a
    # noite) e antes do colo generico/divida
    if _livros:
        var livro_acao: Dictionary = _livros.acao_armario()
        if not livro_acao.is_empty():
            return livro_acao
    # Correcao 2026-12-27: lavar na pia e acao DE LUGAR --
    # filho por perto (quase sempre) sequestrava o T p/ colo e
    # divida na cozinha tambem passava na frente, entao na pia
    # o T nunca lavava. Demanda urgente do filho (degrau>=2)
    # continua na frente; colo generico e divida esperam.
    if _pratos_sujos_na_pia() > 0 and _perto(POS_PIA_COZINHA, 1.6) \
            and not (_perto(_filho.global_position, 1.7)
                and not _filho.esta_dormindo()
                and degrau_demanda_filho() >= 2):
        return {"tipo": "lavar_pratos",
            "rotulo": "T — lavar %d item(ns) na pia"
            % _pratos_sujos_na_pia()}
    if _perto(_filho.global_position, 1.7) \
            and not _filho.esta_dormindo():
        if _pesadelo_ativo:
            return {"tipo": "colo",
                "rotulo": "T — pegar no colo · P — "
                    + "incentivar/acolher (pesadelo)"}
        var degrau := degrau_demanda_filho()
        var tipo_demanda := String(demanda_filho()["tipo"])
        if degrau >= 2 and tipo_demanda == "sono":
            return {"tipo": "dormir_filho",
                "rotulo": "T — colocar o filho pra dormir "
                    + "(custa tempo)"}
        if degrau >= 2 and tipo_demanda in ["sede",
                "banheiro", "higiene", "fome"]:
            return {"tipo": "atender_filho",
                "rotulo": "T — atender: %s (custa tempo)"
                % _texto_demanda()}
        if _filho.sentado_em != "":
            if degrau >= 2:
                return {"tipo": "atender_filho",
                    "rotulo": "T — atender ele sentado: %s"
                    % _texto_demanda()}
            return {"tipo": "info",
                "rotulo": "Ele está sentado — Y chama, "
                    + "B dá objeto"}
        return {"tipo": "colo",
            "rotulo": "T — colo · B — objeto · N — não "
                + "(na frente dele) · P — incentivar"}
    # K35: trancar/destrancar a porta de entrada (T junto
    # dela; a noite, ou a qualquer hora p/ destrancar)
    if _perto(POS_PORTA_ENTRADA, 1.6) \
            and (hora_min >= HORA_RITUAL or _porta_trancada):
        if _porta_entrada_aberta():
            return {"tipo": "info",
                "rotulo": "Porta aberta — fecha (E) pra "
                    + "trancar e fechar a casa"}
        return {"tipo": "trancar_porta",
            "rotulo": "T — %s a porta de entrada" % (
                "destrancar" if _porta_trancada
                else "trancar")}
    # Beber na pia e acao DE LUGAR igual lavar (acima):
    # divida perto nao sequestra quem esta na pia -- o cafe
    # derramado vira divida na bancada a 1,47 m da pia e o
    # T de beber nunca acontecia (flaky do D_SPAM: so caia
    # nas rodadas em que o cafe derramava no sorteio).
    # Filho/porta acima seguem mandando; a divida volta a
    # valer ao sair do raio da pia, junto dela.
    # Ajuste 5: so na pia da COZINHA e so com copo limpo e
    # vazio na mao; sem copo/sujo/com cafe o prompt ensina
    # o que falta (info, T nao bebe) em vez de sumir. No
    # banheiro nao ha T de beber (a torneira de la continua
    # visual + lavar o rosto, sem matar sede).
    if _perto(POS_PIA_COZINHA, 1.4):
        var motivo_agua: String = _main._rotina.motivo_agua_copo() \
            if _main._rotina else \
            "Água só com copo — pegue um copo limpo " \
                + "no armário alto"
        if motivo_agua != "":
            return {"tipo": "info", "rotulo": motivo_agua}
        return {"tipo": "beber_agua",
            "rotulo": "T — beber água no copo (pia da cozinha)"}
    for d in dividas:
        if _perto(d["pos"], 1.5):
            return {"tipo": "divida", "id": d["id"],
                "rotulo": "T — resolver: %s" % d["rotulo"]}
    # K34: info do lixo (enchendo/saco na mao) depois de
    # filho/divida, antes do hobby
    if _gato_lixo_quebra:
        var lixo_info: Dictionary = \
            _gato_lixo_quebra.acao_perto()
        if not lixo_info.is_empty():
            return lixo_info
    # K36: hobby nas ancoras (janela/mesa/sofa) depois de
    # divida/filho e ANTES da planta: a planta fica na mesa
    # de centro, no meio das tres ancoras, e com umidade
    # <75 sequestrava o cha/cantar pra sempre. Na pia o
    # modulo devolve {} (lavar/beber mandam, regressao D2).
    if _onda2:
        var tempo_dela: Dictionary = _onda2.acao_tempo_dela()
        if not tempo_dela.is_empty():
            return tempo_dela
    # K27 antes da agua do gato: os raios se cruzam na
    # abertura sala/corredor e perto da mesa quem esta
    # perto e a planta (no fim do corredor ela fica longe)
    var planta = _main._fase_a.planta_termometro()
    if planta and planta.umidade < 75.0 \
            and _perto(planta.posicao(), 1.5):
        return {"tipo": "regar_planta",
            "rotulo": "T — regar a planta (%s)"
                % planta.rotulo_estado()}
    var tigela: Node3D = _main._fase_a.item("tigela_gato")["no"]
    if _perto(tigela.global_position, 1.5) \
            and gato_nec["agua"] < 70.0:
        return {"tipo": "agua_gato",
            "rotulo": "T — encher a água do gato"}
    # caixa limpa NO LUGAR CERTO: ela fica no banheiro
    if _caixa_gato_no and _perto(
            _caixa_gato_no.global_position, 1.5) \
            and gato_nec["caixa"] > 45.0:
        return {"tipo": "caixa_gato",
            "rotulo": "T — limpar a caixa do gato"}
    if _perto(tigela.global_position, 1.5) \
            and gato_nec["caixa"] > 45.0:
        return {"tipo": "info",
            "rotulo": "Caixa do gato cheia — limpar "
                + "no banheiro"}
    return {}


## Cobranca de retorno pendente hoje (telefone/entrega/
## trabalho_telefone/visita_ignorada) como acao direta no
## T: caminho sempre disponivel pelo celular, mesmo se a
## ligacao/visita garantida nao couber no dia (respiro,
## visita ativa). {} se nenhuma pendente.
func _cobranca_retorno_pendente() -> Dictionary:
    for id in IDS_COBRANCA_RETORNO:
        for e in expectativas:
            if String(e["id"]) == "cobranca_" + id \
                    and e["estado"] == "pendente":
                var rotulos := {
                    "telefone": "T — pagar a cobrança pelo "
                        + "celular (%d)",
                    "entrega": "T — confirmar a entrega "
                        + "(retirar na portaria)",
                    "trabalho_telefone": "T — retornar a "
                        + "ligação do trabalho",
                    "visita_ignorada": "T — ligar de volta "
                        + "pra visita de ontem"}
                var rotulo: String = rotulos[id]
                if id == "telefone":
                    rotulo = rotulo % maxi(
                        int(e.get("valor", 50)), 1)
                return {"tipo": "retorno_cobranca", "id": id,
                    "valor": int(e.get("valor", 50)),
                    "rotulo": rotulo}
    return {}


func _iniciar_canal(tipo: String, rotulo: String,
        duracao: float, id := "") -> bool:
    if not _canal.is_empty():
        _main._avisar(("Já está %s — espera terminar ou move "
            + "pra interromper") % _canal["rotulo"])
        return false
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" or _main._sentado_em != "":
        _main._avisar("Agora não: %s" % (motivo if motivo != ""
            else "ela está sentada — levanta primeiro (E)"))
        return false
    _canal = {"tipo": tipo, "rotulo": rotulo,
        "restante": duracao, "pos": _jogador.global_position,
        "id": id}
    if _ritual_noite:
        _ritual_noite.ao_iniciar_canal(tipo)  # K24/K18 encena
    if _banheiro:
        _banheiro.ao_iniciar_canal(tipo, id)  # Lista 7
    _main._avisar("%s… (mover interrompe)" % rotulo)
    return true


func _concluir_canal(c: Dictionary) -> void:
    match String(c.get("tipo", "")):
        "lavar_pratos":
            var lavados := _lavar_pratos()
            _main._avisar(("Lavou %d item(ns) — pia com %d "
                + "sujo(s)") % [lavados,
                _pratos_sujos_na_pia()])
        "divida":
            for i in dividas.size():
                if dividas[i]["id"] == c["id"]:
                    var d: Dictionary = dividas[i]
                    # K4: arrumar a divida de brinquedo guarda
                    # os espalhados de verdade na caixa
                    if String(d["tipo"]) == "brinquedo" \
                            and _main._fase_a:
                        _main._fase_a.brinquedos_roupa() \
                            .guardar_todos_mae()
                    (d["no"] as Node3D).queue_free()
                    dividas.remove_at(i)
                    _registrar_feito("resolveu: "
                        + String(d["rotulo"]))
                    mae["estresse"] = clampf(
                        mae["estresse"] - 3.0, 0.0, 100.0)
                    _main._avisar("Resolvido: %s" % d["rotulo"])
                    break
        "agua_gato":
            gato_nec["agua"] = 100.0
            _main._fase_a.definir_agua_gato(1.0)
            _registrar_feito("água do gato")
            _main._avisar("Água do gato cheia")
        "regar_planta":
            var planta = _main._fase_a.planta_termometro()
            if planta:
                planta.regar()
                _registrar_feito("planta regada")
                _main._avisar("Planta regada — %s"
                    % planta.rotulo_estado())
        "caixa_gato":
            gato_nec["caixa"] = 5.0
            mae["higiene"] = clampf(mae["higiene"] - 4.0,
                0.0, 100.0)
            _registrar_feito("caixa do gato limpa")
            _main._avisar("Caixa do gato limpa")
        "atender_filho":
            var tipo := String(demanda_filho()["tipo"])
            filho_nec[tipo] = 12.0
            registrar_atencao_filho(10.0, "atender")  # K17
            _registrar_feito("atendeu o filho (%s)" % tipo)
            _devolucao_filho("bem")
        "dormir_filho":
            filho_nec["sono"] = 10.0
            filho_nec["atencao"] = clampf(
                filho_nec["atencao"] - 20.0, 0.0, 100.0)
            _registrar_feito("colocou o filho pra dormir")
            registrar_atencao_filho(20.0, "dormir")  # K17
            # K17: mae pos pra dormir a tarde = soneca feita
            # (sem segunda soneca automatica no mesmo dia)
            if hora_min >= 720.0 and hora_min < 1020.0:
                _soneca_feita_hoje = true
            if _main._pecas["cama_casal"]["colocada"]:
                var cama: Dictionary = \
                    _main._pecas["cama_casal"]
                var centro: Vector3 = (cama["no"] as Node3D) \
                    .global_position
                # cochilo dele a tarde acorda; a noite dorme
                _filho_dorme_ate_min = hora_min + 90.0 \
                    if hora_min < 1140.0 else 9999.0
                _filho.ir_dormir(centro, float(cama["yaw"]))
                _main._avisar("Colocou o filho pra dormir "
                    + "na cama")
            else:
                _main._avisar("Acalmou o sono dele (cama "
                    + "fora do lugar)")
            _devolucao_filho("bem")
        "retorno_cobranca":
            var id_ret := String(c.get("id", ""))
            var feitos := {
                "entrega": "entrega confirmada/retirada",
                "trabalho_telefone":
                    "retornou a ligação do trabalho",
                "visita_ignorada":
                    "ligou de volta pra visita"}
            _registrar_feito(String(feitos.get(id_ret,
                "resolveu a cobrança")))
            _resolver_cobranca(id_ret,
                "retorno feito pelo celular")
            _main._avisar("Cobrança resolvida: %s"
                % String(feitos.get(id_ret, id_ret)))
        "tempo_dela":
            if _onda2:
                var hobby := String(c.get("id", ""))
                var estresse_antes := float(
                    mae.get("estresse", 0.0))
                _onda2.concluir_tempo_dela(hobby)
                if hobby == "caderno":
                    # T3.9 escrever: registra o alivio e
                    # vale o MAIOR dos dois (tempo dela
                    # ja pagou -10*fator; sem duplicar)
                    var alivio_esc: Dictionary = \
                        alivios_estresse.registrar(
                            "escrever", {
                                "estresse":
                                    estresse_antes})
                    if bool(alivio_esc.get("ok", false)):
                        mae["estresse"] = minf(
                            float(mae["estresse"]),
                            float(alivio_esc[
                                "estresse_depois"]))
        "banho_filho", "dentes_filho", "historia", \
                "lavar_roupa":
            if _ritual_noite:
                _ritual_noite.concluir_canal(
                    String(c["tipo"]))
        "banheiro_passo":
            if _banheiro:
                _banheiro.concluir_passo(
                    String(c.get("id", "")))
        "pegar_livro", "guardar_livro", "pegar_cabeceira":
            if _livros:
                _livros.concluir_canal(String(c["tipo"]))
        "pegar_lixo", "jogar_lixo", "consertar_quebra", \
                "chamar_faztudo":
            if _gato_lixo_quebra:
                _gato_lixo_quebra.concluir_canal(
                    String(c["tipo"]))
        "favor_acucar":
            # K40: emprestou; ela retribui daqui a 2 dias
            if favor_vizinha.cumprir(dia):
                mae["estresse"] = clampf(mae["estresse"]
                    - FavorVizinha.ALIVIO_CUMPRIR, 0.0, 100.0)
                _registrar_feito(
                    "emprestou açúcar pra vizinha")
                _main._avisar("A vizinha agradeceu: "
                    + "“te devo uma!”")
        "beber_cafe":
            # so paga se o copo pronto ainda esta na mao
            # (E no meio do canal ja bebeu: sem duplicar)
            if _main._rotina \
                    and _main._rotina.beber_cafe():
                _main._cafe_concluido_seq += 1
                _main._jogador.tocar_animacao(
                    &"preparar_bebida")
        "beber_agua":
            # Ajuste 5: so paga se o copo limpo e vazio
            # continua na mao (pousou/sujou no meio do
            # canal: sem beber do nada). Valores atuais
            # mantidos; o copo continua limpo na mao.
            if _main._rotina \
                    and _main._rotina.copo_limpo_vazio_na_mao():
                mae["sede"] = clampf(mae["sede"]
                    + minf(45.0, 100.0 - mae["sede"]),
                    0.0, 100.0)
                mae["banheiro"] = clampf(
                    mae["banheiro"] + 8.0, 0.0, 100.0)
                # T3.9: agua registra alivio (sede de
                # antes manda; diminishing/teto no modulo)
                var alivio_agua: Dictionary = \
                    alivios_estresse.registrar("agua", {
                        "estresse": float(
                            mae["estresse"]),
                        "sede": float(mae["sede"]) - 45.0})
                if bool(alivio_agua.get("ok", false)):
                    mae["estresse"] = float(
                        alivio_agua["estresse_depois"])
                _main._avisar("Bebeu água — copo continua "
                    + "limpo na mão")
            else:
                _main._avisar(_main._rotina.motivo_agua_copo()
                    if _main._rotina else
                    "Água só com copo limpo na mão")


func _pegar_colo() -> bool:
    var motivo := _motivo_mae_ocupada_logica()
    if _colo or _filho.esta_dormindo() \
            or _filho.sentado_em != "" or motivo != "" \
            or _main._item_na_mao() != "" \
            or _main._sentado_em != "":
        _main._avisar("Agora não dá pra pegar no colo%s"
            % (": " + motivo if motivo != "" else ""))
        return false
    if _cooldown_restante("colo") > 0.0:
        _main._avisar(("Ele acabou de descer — espera %.0f s "
            + "pra pegar de novo") % ceilf(
                _cooldown_restante("colo")))
        return false
    _colo = true
    _colo_t = 0.0
    _prev["colo_pediu"] = false
    _prev["colo_devolveu"] = false
    _filho.sair_da_espera()
    # curto em regra; prolongado com estresse baixo ou hora
    # permitindo (fim de tarde/noite) [Decisao Lukas]
    _colo_limite = 60.0 if mae["estresse"] < 40.0 \
        or hora_min >= 1050.0 else 25.0
    _filho.definir_ativo(false)
    (_filho.get_node("Colisao") as CollisionShape3D) \
        .disabled = true
    # sem beneficio na pegada: acalma ao longo do colo
    _main._avisar("No colo (%s) — mãos ocupadas, anda devagar"
        % ("prolongado" if _colo_limite > 30.0 else "curto"))
    return true


func _soltar_colo(avisar := true) -> void:
    if not _colo:
        return
    _colo = false
    # cooldown maior: pegar/soltar em loop nao farma a
    # devolucao (que tambem rende menos a cada vez no dia)
    _cooldowns["colo"] = _tempo_real + 45.0
    # solta na frente do corpo dela (onde ele ja esta no
    # colo), sem clamp/teleporte entre comodos
    _filho.global_position = _jogador.global_position \
        + _frente_corpo_mae() * 0.55 + Vector3(0.0, 0.02, 0.0)
    (_filho.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _filho.definir_ativo(true)
    var pos: Vector3 = _filho.global_position
    var na_area_ronda: bool = pos.x >= 0.25 and pos.x <= 5.25 \
        and pos.z >= -5.75 and pos.z <= -0.25
    if _pesadelo_ativo and _pesadelo_relaxou_colo \
            and hora_min >= HORA_RITUAL:
        # K29: relaxou no colo; ao soltar, volta pra cama
        _acalmar_pesadelo_logica("colo")
    elif na_area_ronda:
        _filho.iniciar_ronda(1)
        if avisar:
            _main._avisar("Pôs o filho no chão — ele se vira "
                + "pela ronda")
    else:
        _filho.esperar_no_lugar()
        if avisar:
            _main._avisar("Pôs o filho no chão aqui — ele "
                + "espera onde ficou (colo pra trazer)")


func _chamar_filho() -> void:
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "":
        _main._avisar("Chamar agora não: %s" % motivo)
        return
    if _filho.esta_dormindo() or _colo:
        _main._avisar("Ele está dormindo/no colo")
        return
    if _filho.esperando_mae():
        _main._avisar("Ele espera onde ficou — chamar não "
            + "atravessa parede; pega no colo pra trazer")
        return
    if not _cooldown_pronto("chamar", 30.0):
        _main._avisar("Já chamou há pouco — espera %.0f s"
            % ceilf(_cooldown_restante("chamar")))
        return
    if _filho.sentado_em != "":
        _filho.encerrar_sentar()
    _filho.iniciar_ronda(3)  # segue a mae, manhoso
    filho_nec["atencao"] = clampf(filho_nec["atencao"] - 10.0,
        0.0, 100.0)
    registrar_atencao_filho(10.0, "chamar")  # K17
    _main._avisar("Chamou o filho — ele vem atrás dela")


func _dar_objeto() -> void:
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" or _main._sentado_em != "":
        _main._avisar("Dar objeto agora não: %s"
            % (motivo if motivo != ""
                else "ela está sentada — levanta primeiro"))
        return
    if _colo:
        _main._avisar("Ele já está no colo")
        return
    if not _perto(_filho.global_position, 1.9) \
            or _filho.esta_dormindo():
        _main._avisar("Chega perto do filho pra dar um objeto")
        return
    if _objeto_filho_t > 0.0:
        _main._avisar("Ele ainda está com o objeto")
        return
    if not _cooldown_pronto("objeto", 60.0):
        _main._avisar(("Objeto de novo tão cedo não — espera "
            + "%.0f s") % ceilf(_cooldown_restante("objeto")))
        return
    _objeto_filho_t = 90.0
    filho_nec["tedio"] = clampf(filho_nec["tedio"] - 35.0,
        0.0, 100.0)
    filho_nec["atencao"] = clampf(filho_nec["atencao"] - 15.0,
        0.0, 100.0)
    registrar_atencao_filho(15.0, "objeto")  # K17
    _devolucao_filho("bem")
    # K4: com brinquedo na mao/perto da caixa, B entrega o
    # brinquedo de verdade; sem, objeto generico de antes
    var brinq_b = _main._fase_a.brinquedos_roupa() \
        if _main._fase_a else null
    if brinq_b and brinq_b.dar_brinquedo_b():
        return
    _main._avisar("Deu um objeto pra ele — compra minutos "
        + "de ronda tranquila (depois vira bagunça)")


# ---------- K17: soneca da tarde + atencao minima ----------

## Atencao dada registrada (pontos ~ quanto a urgencia
## baixou). Publica p/ modulos (danca/historia) ligarem
## sem conhecer o sistema. Entorno da soneca vale dobrado;
## na janela da birra, interagir acalma o desfecho.
func registrar_atencao_filho(pontos: float,
        _origem := "") -> void:
    if pontos <= 0.0 or not ativo:
        return
    _atencao_dada_dia += pontos
    # K20: atencao da mae alimenta a relacao filho x gato
    # (elogio ignorado no modulo p/ nao dobrar com o K22)
    if _filho and _filho.has_method("registrar_atencao_gato"):
        _filho.registrar_atencao_gato(_origem, pontos)
    if hora_min >= SONECA_ENTORNO_MIN \
            and not _soneca_feita_hoje and not _soneca_ativa:
        _atencao_entorno_dia += pontos  # bonus: vale 2x
    if _soneca_birra_ate_min > 0.0 \
            and hora_min <= _soneca_birra_ate_min:
        _soneca_birra_ate_min = -1.0
        filho_nec["atencao"] = clampf(
            float(filho_nec["atencao"]) - 20.0, 0.0, 100.0)
        filho_nec["tedio"] = clampf(
            float(filho_nec["tedio"]) - 10.0, 0.0, 100.0)
        _filho.set_expressao(&"aliviado")
        _filho_expressao_chave = ""
        _main._avisar("Ela acolheu — a birra da soneca "
            + "passou")


## Saldo que decide o acordar (sem barra: le no corpo/casa).
func saldo_atencao_dia() -> float:
    return _atencao_dada_dia + _atencao_entorno_dia \
        - _atencao_divida_dia


func _sonolento_tarde() -> bool:
    return estado == "dia" and not _soneca_feita_hoje \
        and not _soneca_ativa and not _colo \
        and hora_min >= SONECA_SONOLENTO_MIN \
        and hora_min < SONECA_JANELA_FIM_MIN \
        and not _filho.esta_dormindo()


## Destino = cama de casal, mesmo centro/yaw do sono da
## noite (dormir_filho/abertura). Sem cama no lugar, nao
## inventa coordenada: a janela espera e depois desiste.
func _ligar_visual_soneca() -> bool:
    if not _main._pecas["cama_casal"]["colocada"]:
        return false
    var cama: Dictionary = _main._pecas["cama_casal"]
    var centro: Vector3 = (cama["no"] as Node3D) \
        .global_position
    var yaw := float(cama["yaw"])
    # contrato Agente B (filho_npc); sem ele, sono de sempre
    if _filho.has_method("iniciar_soneca_tarde"):
        return bool(_filho.iniciar_soneca_tarde(centro, yaw))
    _filho_dorme_ate_min = _soneca_ate_min
    _filho.ir_dormir(centro, yaw)
    return true


func _checar_soneca_tarde() -> void:
    if estado != "dia":
        return
    if _soneca_ativa:
        if hora_min >= _soneca_ate_min:
            _encerrar_soneca_tarde()
        elif _filho.has_method("fase_soneca_tarde") \
                and String(_filho.fase_soneca_tarde()) == "" \
                and not _filho.esta_dormindo() \
                and _soneca_inicio_min >= 0.0 \
                and hora_min > _soneca_inicio_min + 20.0:
            # desistiu no caminho (porta fechada/anti-preso):
            # cancela sem desfecho e tenta de novo na janela,
            # demanda nao fica pausada com ele acordado
            _soneca_ativa = false
            _soneca_ate_min = -1.0
            _soneca_inicio_min = -1.0
            _main._avisar("Ele não conseguiu chegar pra " \
                + "soneca — a porta do quarto está aberta?")
        return
    if _soneca_feita_hoje:
        return
    if _sonolento_tarde() and not _soneca_sonolento_avisado:
        _soneca_sonolento_avisado = true
        _main._avisar("%s — ele está sonolento, a soneca "
            + "da tarde está chegando" % hora_texto())
    if hora_min < SONECA_INICIO_MIN:
        return
    if hora_min >= SONECA_JANELA_FIM_MIN:
        # janela passou (colo/dormindo/cama fora): sem
        # punicao, so nao teve soneca hoje
        _soneca_feita_hoje = true
        _main._avisar("A soneca da tarde passou — ele "
            + "segura até a noite")
        return
    if _colo or _filho.esta_dormindo() \
            or _filho.sentado_em != "":
        return  # espera soltar/acordar/levantar na janela
    # ele nao abre portas (igual a noite): cama pede a porta
    # do quarto aberta, senao espera na janela sem punicao
    var porta_q = _main._portas.get("quarto_principal", {})
    if not porta_q.is_empty() and not bool(porta_q["aberta"]) \
            and _filho.global_position.x < 5.5:
        if not _soneca_porta_avisado:
            _soneca_porta_avisado = true
            _main._avisar("Soneca da tarde: ele precisa da " \
                + "porta do quarto aberta pra deitar")
        return
    _soneca_ate_min = hora_min + SONECA_DURACAO_MIN
    if not _ligar_visual_soneca():
        _soneca_ate_min = -1.0
        return  # cama fora ou filho ocupado: tenta de novo
    _soneca_ativa = true
    _soneca_inicio_min = hora_min
    _filho_expressao_chave = ""
    _main._avisar(("%s — soneca da tarde: ele dorme até "
        + "%02d:%02d, a casa respira") % [hora_texto(),
        int(_soneca_ate_min) / 60, int(_soneca_ate_min) % 60])


func _encerrar_soneca_tarde() -> void:
    _soneca_ativa = false
    _soneca_feita_hoje = true
    # manha leve (divida pequena) acorda calmo mesmo sem
    # interacao contada; saldo negativo = atencao de menos
    var calmo := saldo_atencao_dia() >= 0.0 \
        or _atencao_divida_dia < 15.0
    _soneca_desfecho = "calmo" if calmo else "birra"
    if _filho.has_method("encerrar_soneca_tarde"):
        _filho.encerrar_soneca_tarde(calmo)
    elif _filho.esta_dormindo():
        _filho.acordar()
    if _main._cobertor_filho:
        _main._cobertor_filho.visible = false
    _filho_expressao_chave = ""
    if calmo:
        filho_nec["atencao"] = clampf(
            float(filho_nec["atencao"]) - 35.0, 0.0, 100.0)
        filho_nec["tedio"] = clampf(
            float(filho_nec["tedio"]) - 25.0, 0.0, 100.0)
        filho_nec["sono"] = minf(float(filho_nec["sono"]),
            15.0)
        _filho.set_expressao(&"aliviado")
        _registrar_feito("soneca da tarde tranquila")
        if momento_bom == "":
            momento_bom = "ele acordou calmo da soneca"
        _main._avisar("%s — ele acordou calmo da soneca"
            % hora_texto())
        return
    # birra: cobra no corpo e na casa, sem game over.
    # Interagir em 15 min acalma (registrar_atencao_filho).
    filho_nec["atencao"] = maxf(float(filho_nec["atencao"]),
        70.0)
    filho_nec["tedio"] = clampf(float(filho_nec["tedio"])
        + 15.0, 0.0, 100.0)
    filho_nec["sono"] = minf(float(filho_nec["sono"]), 30.0)
    _soneca_birra_ate_min = hora_min \
        + SONECA_BIRRA_JANELA_MIN
    _filho.set_expressao(&"manhoso")
    _filho.fazer_bagunca("soneca_birra")
    var pos: Vector3 = _filho.global_position
    pos.y = 0.06
    _criar_divida("bagunca", "bagunça da birra da soneca",
        _comodo_da_pos(pos), pos, Color(0.95, 0.80, 0.25),
        Vector3(0.34, 0.10, 0.30))
    # K5: sujeira onde ele esta (guard: casa pode nao ter)
    if _main._casa and _main._casa.has_method(
            "forcar_sujeira_em"):
        _main._casa.forcar_sujeira_em(
            _filho.global_position, "filho")
    _main._avisar(("%s — ele acordou manhoso da soneca e "
        + "bagunçou; colo/elogio agora acalma") % hora_texto())


# ---------- K21/K22/K29: nao, incentivo e pesadelo ----------

## Rosto dela segurado uns segundos (nao/incentivo nao sao
## atropelados pelo rosto-corpo da logica).
func _segurar_rosto_mae(nome: StringName, tempo := 2.6) -> void:
    _jogador.set_expressao(nome)
    _expressao_segurada_t = tempo
    _expressao_mae_chave = ""


## K21 (tecla N): repreender SO na frente dele. De costas/de
## longe nao dispara pose nem registra -- o aviso ensina a
## presenca. Registrado, ele murcha; excesso cobra no
## comportamento (bravo, afasta, demora a seguir) e na atencao.
func _repreender_filho() -> bool:
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" or _colo or _main._sentado_em != "":
        _main._avisar("Agora não dá pra repreender%s"
            % (": " + motivo if motivo != ""
                else " — de pé e sem ele no colo"))
        return false
    if _filho.esta_dormindo():
        _main._avisar("Ele está dormindo")
        return false
    if _cooldown_restante("nao") > 0.0:
        return false
    var registro: Dictionary = _filho.registrar_repreensao()
    if not registro["registrou"]:
        _main._avisar("O “não” não registrou: %s" % (
            "ela está longe dele"
            if registro["motivo"] == "longe"
            else "ele está de costas pra ela"
            if registro["motivo"] == "de_costas"
            else "ela está de costas pra ele"))
        return false
    _cooldowns["nao"] = _tempo_real + 4.0
    _filho_reacao_t = 2.6
    _jogador.tocar_animacao(&"nao_filho")
    _segurar_rosto_mae(&"brava_contida")
    if registro["excesso"]:
        filho_nec["atencao"] = clampf(
            filho_nec["atencao"] + 10.0, 0.0, 100.0)
        mae["estresse"] = clampf(mae["estresse"] + 3.0,
            0.0, 100.0)
        _main._avisar("“Não!” de novo — demais: ele se "
            + "afastou bravo e vai demorar a seguir ela")
    else:
        filho_nec["atencao"] = clampf(
            filho_nec["atencao"] + 3.0, 0.0, 100.0)
        _main._avisar("“Não!” — de frente ele registrou "
            + "e murchou")
    return true


## K22 (tecla P): incentivar/elogiar/acolher, contraponto do
## "nao" com o rosto incentivo do atlas. Ele responde
## (aliviado/feliz com gesto), a atencao baixa e uma
## repreensao da janela e reparada. No pesadelo, acalma e
## ele volta pra cama. Cooldown anti-farm de alivio.
func _incentivar_filho() -> bool:
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" or _colo:
        _main._avisar("Agora não dá pra incentivar%s"
            % (": " + motivo if motivo != ""
                else " — ele já está no colo"))
        return false
    if _filho.esta_dormindo():
        _main._avisar("Ele está dormindo — incentivo "
            + "acordado registra melhor")
        return false
    if _cooldown_restante("incentivo") > 0.0:
        _main._avisar("Incentivo de novo tão cedo não — "
            + "espera %.0f s" % ceilf(
                _cooldown_restante("incentivo")))
        return false
    var registro: Dictionary = _filho.registrar_incentivo()
    if not registro["registrou"]:
        _main._avisar("O incentivo não chegou: %s" % (
            "ela está longe dele"
            if registro["motivo"] == "longe"
            else "ela está de costas pra ele"))
        return false
    _cooldowns["incentivo"] = _tempo_real + 20.0
    _filho_reacao_t = 2.6
    if _main._sentado_em == "":
        _jogador.tocar_animacao(&"concordar")
    _segurar_rosto_mae(&"incentivo")
    filho_nec["atencao"] = clampf(filho_nec["atencao"] - 12.0,
        0.0, 100.0)
    registrar_atencao_filho(12.0, "elogio")  # K17
    filho_nec["tedio"] = clampf(filho_nec["tedio"] - 6.0,
        0.0, 100.0)
    mae["estresse"] = clampf(mae["estresse"] - 2.0, 0.0, 100.0)
    _registrar_feito("incentivou o filho")
    # K25: elogio durante/logo apos guardar ensina autonomia
    var brinq_e = _main._fase_a.brinquedos_roupa() \
        if _main._fase_a else null
    if brinq_e:
        brinq_e.ao_elogiar()
    if momento_bom == "":
        momento_bom = "ele sorriu com o incentivo dela"
    if _pesadelo_ativo:
        _acalmar_pesadelo_logica("incentivo")
    else:
        _main._avisar("Incentivou — ele respondeu ao elogio")
    return true


## K29 gancho K19: ler o livro preto (terror) hoje aumenta a
## chance do pesadelo desta noite. Quem chama e a leitura
## futura; hoje nenhum livro e interativo ainda.
func registrar_livro_preto() -> void:
    livro_preto_hoje = true


## Chance do pesadelo ao deitar a noite (1 sorteio/noite).
func chance_pesadelo() -> float:
    var chance := 0.18
    if livro_preto_hoje:
        chance += 0.35
    if float(filho_nec.get("atencao", 0.0)) >= 70.0:
        chance += 0.10
    return clampf(chance, 0.0, 0.65)


## Sorteio ao deitar a noite (19h-21h, filho dormindo) e
## disparo na hora sorteada. Ponte pro terror SEM decidir
## terror: ele acorda chamando, nada acontece na casa.
func _checar_pesadelo() -> void:
    if estado != "dia" or _pesadelo_ativo:
        return
    if not _filho.esta_dormindo() or hora_min < HORA_RITUAL \
            or hora_min >= HORA_FECHAR_DEITAR:
        return
    if not _pesadelo_sorteado:
        _pesadelo_sorteado = true
        if _rng.randf() < chance_pesadelo():
            _pesadelo_dispara_min = hora_min \
                + _rng.randf_range(15.0, 45.0)
    if _pesadelo_dispara_min >= 0.0 \
            and hora_min >= _pesadelo_dispara_min:
        _pesadelo_dispara_min = -1.0
        _disparar_pesadelo()


## Dispara agora (sorteio, foto e teste).
func forcar_pesadelo() -> bool:
    if _pesadelo_ativo or not _filho.esta_dormindo():
        return false
    _pesadelo_sorteado = true
    return _disparar_pesadelo()


func _disparar_pesadelo() -> bool:
    if not _filho.acordar_pesadelo():
        return false
    _pesadelo_ativo = true
    _pesadelo_t = 0.0
    _pesadelo_relaxou_colo = false
    _pesadelos_dia += 1
    filho_nec["atencao"] = maxf(
        float(filho_nec.get("atencao", 0.0)), 65.0)
    mae["estresse"] = clampf(mae["estresse"] + 4.0, 0.0, 100.0)
    _main._avisar("Ele acordou chamando — pesadelo. "
        + "Colo (T) ou incentivo (P) acalmam")
    if _main._fase_a:
        _main._fase_a.mostrar_fala(_filho,
            "mãe… tive um sonho ruim",
            30.0, 1.45)
    evento_disparado.emit("pesadelo", "media")
    return true


func pesadelo_ativo() -> bool:
    return _pesadelo_ativo


## Acolhido (colo relaxou ou incentivo): volta pra cama.
func _acalmar_pesadelo_logica(origem: String) -> bool:
    if not _pesadelo_ativo:
        return false
    if not _main._pecas["cama_casal"]["colocada"]:
        _pesadelo_ativo = false
        _main._avisar("Acalmou ele (cama fora do lugar)")
        return true
    var cama: Dictionary = _main._pecas["cama_casal"]
    var centro: Vector3 = (cama["no"] as Node3D).global_position
    if not _filho.acalmar_pesadelo(centro, float(cama["yaw"])):
        return false
    _pesadelo_ativo = false
    _pesadelo_relaxou_colo = false
    filho_nec["atencao"] = clampf(filho_nec["atencao"] - 25.0,
        0.0, 100.0)
    registrar_atencao_filho(15.0, "pesadelo")  # K17
    filho_nec["sono"] = 15.0
    mae["estresse"] = clampf(mae["estresse"] - 3.0, 0.0, 100.0)
    _registrar_feito("acolheu o filho do pesadelo")
    momento_bom = "ele voltou a dormir depois do pesadelo"
    _main._avisar("Acalmou no %s — ele voltou pra cama"
        % origem)
    return true


## Tempo real: colo relaxa em ~4 s; ignorado por 150 s ele
## volta a dormir sozinho, manhoso (falha suave, sem terror).
func _poll_pesadelo(delta: float) -> void:
    if not _pesadelo_ativo:
        return
    if _colo:
        if _colo_t >= 4.0 and not _pesadelo_relaxou_colo:
            _pesadelo_relaxou_colo = true
            _filho.pesadelo_relaxou_no_colo()
            _main._avisar("Ele relaxou no colo — T põe ele "
                + "de volta na cama")
        return
    _pesadelo_t += delta
    if _pesadelo_t >= 150.0:
        _pesadelo_ativo = false
        filho_nec["atencao"] = 85.0
        mae["estresse"] = clampf(mae["estresse"] + 5.0,
            0.0, 100.0)
        var cama: Dictionary = _main._pecas["cama_casal"]
        if cama["colocada"]:
            var centro: Vector3 = (cama["no"] as Node3D) \
                .global_position
            _filho.acalmar_pesadelo(centro, float(cama["yaw"]))
        _main._avisar("Ele voltou a dormir sozinho, "
            + "manhoso — amanhã pede mais atenção")


# ---------- D6: trabalho e dinheiro ----------

func _poll_trabalho(delta: float) -> void:
    # K8: domingo sem trabalho; sabado so manha (15h e
    # pracinha). Encerra sem cobrar retomada por isso.
    if _trabalhando() and not semana_rotina \
            .trabalho_permitido(dia, hora_min):
        _main._casa.encerrar_trabalho()
        _fechar_trabalho_ui()
        _trabalhando_antes = false
        _bloco_interrompido = false
        if _cooldown_pronto("semana_sem_trabalho", 30.0):
            _main._avisar(semana_rotina \
                .motivo_sem_trabalho(dia, hora_min))
        return
    var trabalhando := _trabalhando()
    if trabalhando and not _trabalhando_antes:
        _abrir_trabalho_ui()
    if not trabalhando and _trabalhando_antes:
        _fechar_trabalho_ui()
        _bloco_interrompido = true  # retomada sempre cobra
    _trabalhando_antes = trabalhando
    # Ressalva: trabalhando em pe, mover ou gesto encerra
    if trabalhando and _main._sentado_em == "":
        var vel := Vector2(_jogador.velocity.x,
            _jogador.velocity.z).length()
        var anim := String(_jogador.animacao_atual())
        if vel > 0.35 or anim in ["reconhecer", "brava",
                "irritada", "confiante", "dispensar", "feliz",
                "concordar", "negar", "pensativa", "nao_filho"]:
            _main._casa.encerrar_trabalho()
            _main._avisar("Parou de trabalhar — progresso "
                + "guardado, E no PC retoma (cobra retomada)")
            return
    if trabalhando and _retomada_t > 0.0:
        _retomada_t -= delta
        _atualizar_trabalho_info()


func _abrir_trabalho_ui() -> void:
    # K16: urgencia aceita abre no lugar dos cartoes,
    # sem cobrar retomada (interrupcao nao pune)
    if _urgente_estado in ["aceita", "aberta"] and _urgente:
        _trabalho_painel.visible = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _aberturas_trabalho_dia += 1
        _retomada_t = 0.0
        _bloco_interrompido = false
        _urgente_estado = "aberta"
        if not _urgente_modulo_estado.is_empty():
            _urgente.restaurar(_urgente_modulo_estado)
            if degrau_demanda_filho() >= 2:
                _urgente_pausado_filho = true
                _urgente.pausar("filho")
            elif _urgente.esta_pausado:
                _urgente.retomar()
        else:
            _urgente.abrir(dia * 7919 + 16, 1)
        _atualizar_celular(true)
        return
    _trabalho_painel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _aberturas_trabalho_dia += 1
    if _bloco_interrompido or _aberturas_trabalho_dia > 1:
        _retomada_t = 6.0
        _bloco_interrompido = false
        _main._avisar("Retomando o fio… 6 s sem produzir "
            + "(progresso não apagou)")
    if _main._sentado_em == "":
        _main._avisar("Trabalhando em pé (sem cadeira) — "
            + "G/mover encerra, E no PC retoma")
    if _cartoes_ui.is_empty():
        _nova_rodada_trabalho()
    _atualizar_trabalho_info()


func _fechar_trabalho_ui() -> void:
    # K16: levantar congela prazo/tabuleiro p/ retomar
    if _urgente_estado == "aberta" and _urgente:
        _urgente_modulo_estado = _urgente.estado()
        _urgente.fechar()
        _urgente_estado = "aceita"
        _urgente_pausado_filho = false
    _trabalho_painel.visible = false
    if ativo and estado != "leitura":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _nova_rodada_trabalho() -> void:
    _cartoes_ui.clear()
    _cartao_sel = -1
    var cores: Array = []
    for i in 6:
        cores.append(_rng.randi() % CORES_TRABALHO.size())
    for i in 6:
        _cartoes_ui.append({"cor": cores[i], "feito": false})
    _reconstruir_botoes_trabalho()


func _reconstruir_botoes_trabalho() -> void:
    var grade := _trabalho_painel.get_node("Caixa/Grade") \
        as GridContainer
    for filho in grade.get_children():
        filho.queue_free()
    for i in _cartoes_ui.size():
        var c: Dictionary = _cartoes_ui[i]
        var dados: Array = CORES_TRABALHO[int(c["cor"])]
        var botao := Button.new()
        botao.custom_minimum_size = Vector2(118, 44)
        botao.text = ("✓ " if c["feito"] else "") \
            + "%d · demanda %s" % [i + 1, dados[0]]
        botao.disabled = bool(c["feito"])
        var estilo := StyleBoxFlat.new()
        estilo.bg_color = (dados[1] as Color).darkened(
            0.45 if c["feito"] else 0.15)
        estilo.border_color = Color.WHITE if i == _cartao_sel \
            else Color(0, 0, 0, 0.4)
        estilo.set_border_width_all(4 if i == _cartao_sel else 1)
        estilo.set_corner_radius_all(8)
        botao.add_theme_stylebox_override("normal", estilo)
        botao.add_theme_stylebox_override("hover", estilo)
        botao.add_theme_stylebox_override("disabled", estilo)
        botao.add_theme_color_override("font_color", Color.WHITE)
        var indice := i
        botao.pressed.connect(func() -> void:
            _selecionar_cartao(indice))
        grade.add_child(botao)


func _selecionar_cartao(i: int) -> void:
    if _main._modal_aberto():
        return
    if _retomada_t > 0.0:
        _main._avisar("Retomando o fio… espera %.0f s"
            % ceilf(_retomada_t))
        return
    if i < 0 or i >= _cartoes_ui.size() \
            or _cartoes_ui[i]["feito"]:
        return  # cartao feito nao seleciona nem paga de novo
    _cartao_sel = i
    _reconstruir_botoes_trabalho()
    _atualizar_trabalho_info()


## Janela do expediente (Biblia 4.2): 07:30-12:00 e
## 13:00-17:30. Fora dela e hora extra com custo.
func _no_expediente() -> bool:
    return (hora_min >= 450.0 and hora_min < 720.0) \
        or (hora_min >= 780.0 and hora_min < 1050.0)


func _teto_tarefas_hora() -> int:
    # dia de renda garantida: teto de expediente o dia
    # todo (a entrega prometida e alcancavel)
    return TETO_TAREFAS_HORA_EXPEDIENTE \
        if _no_expediente() \
            or dia == _renda_garantida_dia \
        else TETO_TAREFAS_HORA_EXTRA


func _tarefas_nesta_hora() -> int:
    return int(_trabalho_hora.get(int(hora_min) / 60, 0))


func _agrupar(grupo: int) -> bool:
    if _urgente_estado == "aberta":
        return false  # K16: cartao nao paga na urgencia
    if _main._modal_aberto():
        return false
    if not _trabalhando() or _cartao_sel < 0 \
            or _retomada_t > 0.0:
        return false
    # decisao registrada: 20 dinheiros por tarefa POR HORA
    # de jogo -- teto por hora, nao clique infinito
    if _tarefas_nesta_hora() >= _teto_tarefas_hora():
        _main._avisar(("Teto da hora: %d tarefa(s) paga(s) "
            + "nesta hora (%s) — próxima hora libera")
            % [_teto_tarefas_hora(),
            "horário de trabalho" if _no_expediente()
                else "hora extra"])
        return false
    var c: Dictionary = _cartoes_ui[_cartao_sel]
    if c["feito"]:
        return false
    var dados: Array = CORES_TRABALHO[int(c["cor"])]
    if int(dados[2]) != grupo:
        mae["estresse"] = clampf(mae["estresse"] + 3.0, 0.0, 100.0)
        _main._avisar(("Grupo errado pra demanda %s — "
            + "estresse sobe, cartão fica") % dados[0])
        Audio.efeito("select", 2.0, true)
        return false
    c["feito"] = true
    _cartao_sel = -1
    tarefas_dia += 1
    _trabalho_hora[int(hora_min) / 60] = \
        _tarefas_nesta_hora() + 1
    saldo += PAGAMENTO_TAREFA
    if _no_expediente():
        mae["estresse"] = clampf(mae["estresse"] - 1.0,
            0.0, 100.0)
    else:
        mae["estresse"] = clampf(mae["estresse"] + 2.0,
            0.0, 100.0)  # hora extra cobra no corpo
    Audio.efeito("confirme", 0.0, true)
    _main._avisar(("Demanda agrupada: +R$ %d "
        + "(tarefas hoje: %d)")
        % [PAGAMENTO_TAREFA, tarefas_dia])
    var restantes := 0
    for outro in _cartoes_ui:
        if not outro["feito"]:
            restantes += 1
    if restantes == 0:
        _registrar_feito("rodada de demandas concluída")
        _nova_rodada_trabalho()
    else:
        _reconstruir_botoes_trabalho()
    _atualizar_trabalho_info()
    _atualizar_celular(true)
    return true


func _atualizar_trabalho_info() -> void:
    if _trabalho_info:
        _trabalho_info.text = "Freelancer T.I. — selecione a " \
            + "cor e agrupe (teclas 1-6 e 7/8/9)\n" \
            + ("Retomando o fio: %.0f s\n" % ceilf(_retomada_t)
            if _retomada_t > 0.0 else "") \
            + "Tarefas hoje: %d · +R$ %d/tarefa · teto %d/h " \
            % [tarefas_dia, PAGAMENTO_TAREFA,
                _teto_tarefas_hora()] \
            + "(%d nesta hora, %s) · saldo R$ %d · " \
            % [_tarefas_nesta_hora(),
                "horário de trabalho" if _no_expediente()
                    else "hora extra +estresse", saldo] \
            + "levantar interrompe sem apagar" 


## Teclas do trabalho consomem antes do main (1/2/3 de teste).
func consumiu_tecla_trabalho(event: InputEvent) -> bool:
    if _urgente_estado == "aberta":
        return false  # K16
    if not ativo or not _trabalhando() \
            or _main._modal_aberto():
        return false
    if not (event is InputEventKey and event.pressed
            and not event.echo):
        return false
    var codigo := (event as InputEventKey).keycode
    if codigo >= KEY_1 and codigo <= KEY_6:
        _selecionar_cartao(codigo - KEY_1)
        return true
    if codigo >= KEY_7 and codigo <= KEY_9:
        _agrupar(codigo - KEY_7)
        return true
    return false


# ---------- K16: trabalho urgente no PC ----------
## Ligacao seg-sex (dia>=2, ~60% deterministico), T aceita,
## Y/ignorar custo zero. Aceita roda no PC (Lights Out) no
## lugar dos cartoes; filho degrau>=2 pausa prazo sem punir;
## concluir +60 no prazo/+40 fora (tarefas_dia+1, teto+2);
## prazo +4 estresse 1x; domingo/sabado fora na v1.
func _poll_urgente(_delta: float) -> void:
    if estado != "dia":
        return
    if _urgente_estado == "aberta" and _urgente:
        if degrau_demanda_filho() >= 2:
            if not _urgente.esta_pausado:
                _urgente_pausado_filho = true
                _urgente.pausar("filho")
                _main._avisar("Filho chamou — urgência "
                    + "pausada, o prazo também parou")
                _atualizar_celular(true)
        elif _urgente_pausado_filho and _urgente.esta_pausado:
            _urgente_pausado_filho = false
            _urgente.retomar()
            _atualizar_celular(true)
        return
    if _urgente_estado != "" or _urgente_dia == dia:
        return
    if dia < 2 or not SemanaRotina.eh_dia_util(dia):
        return
    if (dia * 37) % 10 >= 6:
        return  # nem todo dia: continua evento
    var inicio := 510.0 if dia % 2 == 0 else 900.0
    var fim := inicio + (180.0 if dia % 2 == 0 else 120.0)
    if hora_min < inicio or hora_min >= fim:
        return
    if _respiro_t > 0.0 or not _telefone.is_empty() \
            or not _escolha.is_empty() \
            or not _canal.is_empty() or _colo \
            or _soneca_ativa or _sonolento_tarde() \
            or degrau_demanda_filho() >= 2 \
            or float(mae.get("estresse", 0.0)) >= 85.0 \
            or (_main._visita and _main._visita.ativo()) \
            or favor_vizinha.estado in \
                ["pedido_na_porta", "retribuicao_na_porta"]:
        return
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" and not _trabalhando():
        return
    if disparar_evento("telefone", "urgente"):
        _urgente_estado = "ligando"
        _urgente_dia = dia
        _atualizar_celular(true)


func _urgente_concluido(resultado: Dictionary) -> void:
    var dentro := bool(resultado.get("dentro_do_prazo", true))
    var pagamento := 60 if dentro else 40
    saldo += pagamento
    tarefas_dia += 1
    _trabalho_hora[int(hora_min) / 60] = \
        _tarefas_nesta_hora() + 2
    if dentro:
        mae["estresse"] = clampf(
            float(mae["estresse"]) - 2.0, 0.0, 100.0)
    _urgente_estado = "feita"
    _urgente_modulo_estado.clear()
    _urgente_pausado_filho = false
    _registrar_feito("entregou a urgência do trabalho")
    Audio.efeito("confirme", 0.0, true)
    _main._avisar("Urgência entregue: +R$ %d%s"
        % [pagamento, "" if dentro
            else " (fora do prazo, sem mágoa)"])
    if _trabalhando():
        _trabalho_painel.visible = true
        if _cartoes_ui.is_empty():
            _nova_rodada_trabalho()
        _atualizar_trabalho_info()
    _atualizar_celular(true)


func _urgente_prazo() -> void:
    mae["estresse"] = clampf(
        float(mae["estresse"]) + 4.0, 0.0, 100.0)
    _main._avisar("Prazo da urgência estourou — dá pra "
        + "terminar, prêmio menor, sem game over")
    _atualizar_celular(true)


func _urgente_cancelado(_motivo: String) -> void:
    # deixar pra depois: estado guarda, volta no proximo PC
    if _urgente:
        _urgente_modulo_estado = _urgente.estado()
    _urgente_estado = "aceita"
    _urgente_pausado_filho = false
    mae["estresse"] = clampf(
        float(mae["estresse"]) + 2.0, 0.0, 100.0)
    _main._avisar("Urgência pra depois — E no PC retoma "
        + "do mesmo ponto")
    if _trabalhando():
        _trabalho_painel.visible = true
        if _cartoes_ui.is_empty():
            _nova_rodada_trabalho()
        _atualizar_trabalho_info()
    _atualizar_celular(true)


func _texto_urgente_celular() -> String:
    match _urgente_estado:
        "ligando":
            return "[trabalho] ⚠ Ligação do trabalho — T atende"
        "escolha":
            return "[trabalho] ⚠ Urgência: T aceita · Y agora não"
        "aceita":
            return "[trabalho] ⚠ Urgência aceita — E no PC pra começar"
        "aberta":
            return "[trabalho] ⚠ Urgência no PC — " + \
                ("pausada, filho chamou" \
                if _urgente_pausado_filho else "prazo correndo")
    return ""


# ---------- D7: eventos dirigidos ----------

func _poll_eventos(delta: float) -> void:
    # telefone tocando: escolha atender (T) ou deixar
    if not _telefone.is_empty():
        _telefone["restante"] = float(_telefone["restante"]) \
            - delta
        if float(_telefone["restante"]) <= 0.0:
            var tipo := String(_telefone["tipo"])
            _telefone.clear()
            if tipo == "cobranca":
                _registrar_cobranca("telefone",
                    "Pagar a cobrança do telefone (50)",
                    "cobrança", "telefone", 50)
                mae["estresse"] = clampf(
                    mae["estresse"] + 4.0, 0.0, 100.0)
                _main._avisar("Não atendeu a cobrança — "
                    + "ela volta amanhã")
            elif tipo == "entrega":
                if _respiro_t > 0.0 or (_main._visita
                        and _main._visita.ativo()):
                    # respiro cobre entrega ignorada: vira
                    # cobranca, nao empilha visita agora
                    _registrar_cobranca("entrega",
                        "Receber a entrega que ficou pra "
                        + "amanhã", "entrega", "entrega")
                    _main._avisar("Entrega ignorada no "
                        + "respiro — carteiro volta amanhã")
                else:
                    _main._avisar("Entrega não atendida — "
                        + "carteiro passa depois")
                    disparar_evento("visita_carteiro")
            elif tipo == "urgente":
                _urgente_estado = "feita"  # ignorar: custo zero
                _main._avisar("Trabalho parou de ligar — "
                    + "sem custo, fica pra outro dia")
                _atualizar_celular(true)
            else:
                _main._avisar("Telefone parou de tocar")
    # visita: balao placeholder na conversa
    if _main._visita:
        var est: String = _main._visita.estado()
        if est in ["conversa_porta", "conversa_dentro"] \
                and _visita_estado_ant != est:
            _fala_visita()
        if est == "" and _visita_estado_ant != "":
            _favor_visita_saiu()  # K40: adia sem punir
            _visita_extra_domingo_ativa = false  # T2.5
        _visita_estado_ant = est
    _poll_favor_vizinha()  # K40: pedido/retribuicao
    # gato na bancada: uma vez comedia, depois so estresse alto
    var gp: Vector3 = _gato.global_position
    var na_bancada := gp.y > 0.75 and gp.x > 1.4 and gp.x < 4.4 \
        and gp.z < -4.6
    if na_bancada and not _gato_bancada_dentro:
        _gato_bancada_vezes += 1
        if _gato_bancada_vezes == 1:
            mae["estresse"] = clampf(mae["estresse"] - 3.0,
                0.0, 100.0)
            momento_bom = "o gato na bancada (comédia)"
            _main._avisar("O gato subiu na bancada — "
                + "comédia da primeira vez")
        elif mae["estresse"] > 60.0:
            mae["estresse"] = clampf(mae["estresse"] + 4.0,
                0.0, 100.0)
            _main._avisar("Gato na bancada de novo — "
                + "com esse estresse, só irrita")
    _gato_bancada_dentro = na_bancada
    _poll_cobrancas_garantidas()
    # diretor por estado (hora/estresse/caos), com respiro
    if _respiro_t > 0.0:
        _respiro_t -= delta
        return
    if hora_min < 420.0 or hora_min > 1260.0 \
            or not _telefone.is_empty() \
            or not _escolha.is_empty() \
            or (_main._visita and _main._visita.ativo()):
        return
    var caos := 100.0 - organizacao()
    _evento_timer -= delta * (1.0 + mae["estresse"] / 120.0
        + caos / 150.0)
    if _evento_timer > 0.0:
        return
    _evento_timer = _rng.randf_range(85.0, 150.0)
    var sorteio := _rng.randf()
    if (mae["estresse"] > 70.0 or caos > 55.0) and sorteio < 0.35:
        disparar_evento("sobrecarga")
    elif sorteio < 0.55:
        disparar_evento(["filho_pede_agua", "gato_mia",
            "telefone"][ _rng.randi() % 3])
    else:
        disparar_evento(["gato_derruba", "telefone", "visita",
            "filho_bagunca"][_rng.randi() % 4])


## Ligacao/visita GARANTIDA de manha (>=08:00, uma vez por
## dia e por id) quando ha cobranca de retorno pendente:
## com saldo saudavel a cobranca de telefone tambem toca,
## a entrega tambem liga, o trabalho tambem retorna e a
## visita de ontem tambem volta -- nenhuma cobranca
## depende do sorteio do diretor pra ser resolvivel.
## Se respiro/visita/telefone ocuparem a manha, tenta de
## novo a cada tick ate caber (prazo e fim de dia, e o
## retorno direto no T continua disponivel o dia todo).
func _poll_cobrancas_garantidas() -> void:
    if estado not in ["dia", "abertura"] \
            or hora_min < 480.0 or hora_min >= 1260.0 \
            or _respiro_t > 0.0 \
            or not _telefone.is_empty() \
            or not _escolha.is_empty() \
            or (_main._visita and _main._visita.ativo()):
        return
    var mapa := {"telefone": "cobranca",
        "entrega": "entrega",
        "trabalho_telefone": "trabalho"}
    for id in IDS_COBRANCA_RETORNO:
        if _cobranca_disparada_dia.get(id, false):
            continue
        var pendente := false
        for e in expectativas:
            if String(e["id"]) == "cobranca_" + id \
                    and e["estado"] == "pendente":
                pendente = true
        if not pendente:
            continue
        var disparou := false
        if id == "visita_ignorada":
            disparou = disparar_evento("visita", "visita_f1")
        else:
            disparou = disparar_evento("telefone",
                String(mapa[id]))
        if disparou:
            _cobranca_disparada_dia[id] = true
        return  # uma por vez; as outras no proximo tick livre


func disparar_evento(tipo: String, forcado := "") -> bool:
    if not ativo or estado == "leitura" \
            or get_tree().paused:
        return false
    # respiro pos-sobrecarga e de verdade: nem evento do
    # diretor nem tecla manual empilham visita/telefone
    if _respiro_t > 0.0 and tipo in ["telefone", "visita",
            "visita_carteiro", "gato_derruba", "sobrecarga"]:
        return false
    if tipo == "telefone" and (not _telefone.is_empty()
            or not _escolha.is_empty()):
        return false
    # K16: nada empilha sobre urgencia aceita/aberta
    if _urgente_estado in ["aceita", "aberta"] and tipo in \
            ["telefone", "visita", "visita_carteiro",
            "sobrecarga"]:
        return false
    # K17: soneca e respiro de verdade -- nada dele cobra
    if _soneca_ativa and tipo in ["filho_bagunca",
            "filho_pede_agua"]:
        return false
    if tipo in ["visita", "visita_carteiro"] \
            and _main._visita and _main._visita.ativo():
        return false
    match tipo:
        "filho_pede_agua":
            filho_nec["sede"] = clampf(filho_nec["sede"] + 35.0,
                0.0, 100.0)
            _main._avisar("Cotidiano: o filho pede água")
            evento_disparado.emit(tipo, "cotidiano")
        "gato_mia":
            _main._avisar(("Cotidiano: o gato mia — comida %d, "
                + "água %d, caixa %d") % [int(gato_nec["comida"]),
                int(gato_nec["agua"]), int(gato_nec["caixa"])])
            evento_disparado.emit(tipo, "cotidiano")
        "filho_bagunca":
            _filho.fazer_bagunca("evento")
            var pos: Vector3 = _filho.global_position
            pos.y = 0.06
            _criar_divida("bagunca", "bagunça do filho",
                "sala", pos, Color(0.95, 0.80, 0.25),
                Vector3(0.34, 0.10, 0.30))
            evento_disparado.emit(tipo, "complicacao")
        "gato_derruba":
            var pos: Vector3 = _gato.global_position
            pos.y = 0.05
            pos.x = clampf(pos.x, 0.5, 5.0)
            pos.z = clampf(pos.z, -5.5, -0.5)
            _criar_divida("copo", "copo derrubado pelo gato",
                "sala", pos, Color(0.45, 0.75, 0.95),
                Vector3(0.16, 0.10, 0.16))
            mae["estresse"] = clampf(mae["estresse"] + 3.0,
                0.0, 100.0)
            _main._avisar("Complicação: barulho — o gato "
                + "derrubou um copo (T limpa, ou vira dívida)")
            evento_disparado.emit(tipo, "complicacao")
        "telefone":
            var tipos := ["entrega", "telemarketing", "trabalho"]
            if saldo < 400:
                tipos.append("cobranca")
            if not cobrancas_amanha.is_empty():
                tipos = ["cobranca"]
            var qual: String = forcado if forcado in [
                "cobranca", "entrega", "trabalho",
                "telemarketing", "urgente"] else tipos[
                _rng.randi() % tipos.size()]
            _telefone = {"tipo": qual, "restante":
                20.0 if qual == "urgente" else 14.0}
            Audio.telefone()
            # filtrar com sentido: quem liga so ao atender
            _main._avisar("Telefone tocando (número "
                + "desconhecido) — T atende e filtra, "
                + "ignorar tem custo")
            evento_disparado.emit(tipo, "complicacao")
        "visita", "visita_carteiro":
            var id := "carteiro_m" if tipo == "visita_carteiro" \
                else (forcado if forcado != ""
                    else _visita_por_estado())
            if _main._visita and _main._visita.tocar_campainha(id):
                _main.campainha_tocou.emit()
                evento_disparado.emit(tipo, "complicacao")
            else:
                return false
        "sobrecarga":
            filho_nec["atencao"] = clampf(
                filho_nec["atencao"] + 40.0, 0.0, 100.0)
            disparar_evento("gato_derruba")
            disparar_evento("telefone")
            mae["estresse"] = clampf(mae["estresse"] + 5.0,
                0.0, 100.0)
            _respiro_t = 120.0
            _main._avisar("Sobrecarga: tudo junto. Depois "
                + "disto, respiro sem evento novo")
            evento_disparado.emit(tipo, "sobrecarga")
        _:
            return false
    return true


func _visita_por_estado() -> String:
    if _main._rotina and _main._rotina.esta_cozinhando() \
            and _rng.randf() < 0.4:
        return "bombeiro_m"  # cheiro de comida no fogo
    if degrau_demanda_filho() >= 3 and _rng.randf() < 0.4:
        return "policial_f"  # barulho do choro
    if dividas.size() >= 3 and _rng.randf() < 0.4:
        return "faztudo_m"
    if hora_min < 720.0:
        return "carteiro_f"
    return ["visita_f1", "visita_m1", "visita_f2",
        "visita_m2"][_rng.randi() % 4]


## K40: dispara pedido/retribuicao da vizinha na janela
## calma (09-17h), sem empilhar em respiro/telefone/
## escolha/visita/canal. Reusa a campainha visita_f1.
func _poll_favor_vizinha() -> void:
    if estado not in ["dia", "abertura"]:
        return
    # aceitou mas o canal foi interrompido e ela ainda esta
    # aqui: a escolha volta (nada se perde, sem orfa)
    if favor_vizinha.estado == "aceito" \
            and _escolha.is_empty() and _canal.is_empty() \
            and _favor_visita_ativa and _main._visita \
            and _main._visita.ativo():
        _escolha = {"tipo": "favor_vizinha",
            "rotulo": "T — emprestar o açúcar "
                + "(4 s) · Y — agora não dá"}
        return
    if _respiro_t > 0.0 or not _telefone.is_empty() \
            or not _escolha.is_empty() \
            or not _canal.is_empty() \
            or (_main._visita and _main._visita.ativo()):
        return
    var tipo: String = favor_vizinha.devido(dia, hora_min)
    if tipo == "":
        return
    if disparar_evento("visita", "visita_f1"):
        favor_vizinha.marcar_disparo(tipo, dia)
        _favor_visita_ativa = true


## K8: sabado ~15h convite da pracinha (espaco/cutscene
## sao K9/Lista 4 -- aqui nao finge pracinha; cumprir e
## sair de casa com o filho perto/colo, expirar e suave)
## e domingo visita extra alem da comum (sem trabalho,
## visitas podem aumentar). Sem empilhar visita/telefone/
## escolha/canal/respiro.
func _poll_semana() -> void:
    if estado not in ["dia", "abertura"]:
        return
    if semana_rotina.pracinha_devida_agora(dia, hora_min):
        semana_rotina.marcar_pracinha(dia)
        _main._avisar("15h de sábado — hora da pracinha "
            + "com o filho (sair de casa com ele; "
            + "se não der, sem punição)")
        _atualizar_celular(true)
    # cumpriu o convite: fora da planta da casa com o
    # filho perto (area comum onde a pracinha vai ficar)
    if semana_rotina.eh_sabado(dia) and hora_min >= 900.0 \
            and not ("saiu pra pracinha" in feito_dia):
        var pos: Vector3 = _jogador.global_position
        var fora: bool = pos.x < 0.0 or pos.x > 10.0 \
            or pos.z > 0.0 or pos.z < -6.0
        var filho_perto: bool = _colo or (_filho != null \
            and _filho.global_position \
                .distance_to(pos) < 3.5)
        if fora and filho_perto:
            _registrar_feito("saiu pra pracinha")
            mae["estresse"] = clampf(
                mae["estresse"] - 4.0, 0.0, 100.0)
            _main._avisar("Pracinha de sábado — ela "
                + "brinca com o filho e volta")
            # T2.8: cutscene (criancas olham/fogem, mae
            # brinca sozinha com o filho), 1x por sabado
            if _cutscene_pracinha \
                    and _pracinha_cena_dia != dia \
                    and _cutscene_travada == "":
                # trava input/camera/relogio; filho sai da
                # ronda (a cena move os dois); falas no
                # balao via sinal fala; volta p/ onde ela
                # estava ao sair (pos_casa real)
                _travar_cutscene("pracinha", false)
                if _filho:
                    _filho.definir_ativo(false)
                if _cutscene_pracinha.disparar({
                        "dia": dia, "hora_min": hora_min,
                        "ja_disparou_hoje": false,
                        "final_ativo": _final_rodando,
                        "atores": {"mae": _jogador,
                            "filho": _filho},
                        "pos_casa_mae": pos,
                        "pos_casa_filho":
                            pos + Vector3(0.6, 0, 0)}):
                    _pracinha_cena_dia = dia
                else:
                    _destravar_cutscene()
                    if _filho:
                        _filho.definir_ativo(true)
    if _respiro_t > 0.0 or not _telefone.is_empty() \
            or not _escolha.is_empty() \
            or not _canal.is_empty() or _soneca_ativa \
            or (_main._visita and _main._visita.ativo()):
        return
    # horario da extra varia por domingo (desenho inicial:
    # 10h + deslocamento deterministico, dentro da janela)
    var hora_extra := 600.0 + float((dia * 37) % 240)
    if hora_min >= hora_extra and semana_rotina \
            .visita_extra_devida_agora(dia, hora_min):
        # T2.5: gate desligado = forcado "" (selecao de
        # sempre, sem _rng a mais); gate ligado = extra
        # sempre visita comum, nunca profissional
        var forcado := ""
        if _t25_domingo_ligado():
            forcado = ["visita_f1", "visita_m1",
                "visita_f2", "visita_m2"][
                _rng.randi() % 4]
        if disparar_evento("visita", forcado):
            semana_rotina.marcar_visita_extra(dia)
            _visita_extra_domingo_ativa = true  # T2.5


## K40: a visita foi embora. Pedido nao resolvido adia sem
## punir e limpa a escolha (nunca orfa); retribuicao nao
## atendida volta amanha. Visita generica nao entra aqui.
func _favor_visita_saiu() -> void:
    if not _favor_visita_ativa:
        return
    _favor_visita_ativa = false
    if favor_vizinha.estado in ["pedido_na_porta", "aceito"]:
        if String(_escolha.get("tipo", "")) \
                == "favor_vizinha":
            _escolha.clear()
        favor_vizinha.recusar_ou_ignorar(dia, false)
        _main._avisar("A vizinha foi embora — "
            + "ela tenta outro dia, sem mágoa")
    elif favor_vizinha.estado == "retribuicao_na_porta":
        favor_vizinha.adiar_retribuicao(dia)
        _main._avisar("A vizinha não conseguiu entregar "
            + "— volta amanhã")


## K40: conversa da vizinha. Pedido abre a escolha T/Y
## existente; retribuicao aplica o efeito real ao atender
## (marmita nas necessidades, ou bloco com o filho). O
## balao depende do corpo (npc pode vir null no spawn
## async), a logica nao: escolha/efeito acontecem igual.
func _fala_favor_vizinha(npc: Node3D) -> void:
    _registrar_feito("atendeu a vizinha")
    if favor_vizinha.estado == "pedido_na_porta":
        if npc:
            _main._fase_a.mostrar_fala(npc,
                "Oi! Você tem um pouquinho de açúcar "
                + "pra me emprestar?", 5.0, 1.95)
        _escolha = {"tipo": "favor_vizinha",
            "rotulo": "T — emprestar o açúcar "
                + "(4 s) · Y — agora não dá"}
        _main._avisar("A vizinha pede um pouquinho de "
            + "açúcar emprestado")
        return
    var tipo: String = favor_vizinha.aplicar_retribuicao(
        dia, hora_min)
    if tipo == "marmita":
        if npc:
            _main._fase_a.mostrar_fala(npc,
                "Trouxe uma marmita pra vocês — "
                + "obrigada pelo açúcar!", 5.0, 1.95)
        mae["fome"] = clampf(mae["fome"]
            + FavorVizinha.MARMITA_FOME_MAE, 0.0, 100.0)
        filho_nec["fome"] = clampf(filho_nec["fome"]
            - FavorVizinha.MARMITA_FOME_FILHO, 0.0, 100.0)
        mae["estresse"] = clampf(mae["estresse"]
            - FavorVizinha.MARMITA_ALIVIO, 0.0, 100.0)
        _registrar_feito("a vizinha trouxe marmita")
        if momento_bom == "":
            momento_bom = "a vizinha retribuiu com marmita"
        _main._avisar("A vizinha retribuiu: marmita pronta "
            + "pra mãe e filho")
    elif tipo == "filho":
        if npc:
            _main._fase_a.mostrar_fala(npc,
                "Hoje eu fico com ele um pouco — "
                + "respira, vizinha.", 5.0, 1.95)
        filho_nec["atencao"] = clampf(filho_nec["atencao"]
            - FavorVizinha.FILHO_ATENCAO_ALIVIO, 0.0, 100.0)
        filho_nec["tedio"] = clampf(filho_nec["tedio"]
            - FavorVizinha.FILHO_TEDIO_ALIVIO, 0.0, 100.0)
        # K17: atencao recebida conta no saldo da soneca
        registrar_atencao_filho(
            FavorVizinha.FILHO_ATENCAO_ALIVIO, "vizinha")
        _registrar_feito("a vizinha ficou com o filho")
        if momento_bom == "":
            momento_bom = "a vizinha ficou com o filho"
        _main._avisar(("A vizinha fica com o filho por "
            + "%.0f min — atenção/tédio dele "
            + "pausam") % FavorVizinha.FILHO_BLOCO_MIN)


## T2.5: gate efetivo = aprovacao de campanha OU A/B
## dev (F5). Sem os dois, a camada inteira e inerte.
func _t25_domingo_ligado() -> bool:
    return T25_DOMINGO_APROVADO or _t25_domingo_ab_dev


## T2.5 (puro/testavel): categoria da fala da visita
## extra de domingo, ou "" = nao se aplica (cai no
## placeholder de sempre). sinais: {tempo_ativo_s,
## estresse, energia, beleza, organizacao, escalada}.
## Leitura inocente completa: so cansaco/casa/semanas
## pesando -- nunca "sabe de algo", nunca pista.
static func t25_categoria_fala(ligado: bool,
        extra_domingo: bool, profissional: bool,
        favor: bool, sinais: Dictionary) -> String:
    if not ligado or not extra_domingo or profissional \
            or favor:
        return ""
    # 1a hora de campanha protegida (sem sinal = protegido)
    if float(sinais.get("tempo_ativo_s", 0.0)) \
            < T25_PRIMEIRA_HORA_S:
        return ""
    var cansaco: bool = float(sinais.get("estresse", 0.0)) \
            >= T25_ESTRESSE_CANSACO \
        or float(sinais.get("energia", 100.0)) \
            < T25_ENERGIA_CANSACO
    var casa: bool = float(sinais.get("beleza", 100.0)) \
            < T25_BELEZA_CASA \
        or float(sinais.get("organizacao", 100.0)) \
            < T25_ORG_CASA
    if (cansaco or casa) and int(sinais.get(
            "escalada", 0)) >= T25_ESCALADA_PREOCUPACAO:
        return "preocupacao"
    if casa:
        return "casa"
    if cansaco:
        return "cansaco"
    return "acolhida"


## T2.5 (puro/testavel): fala da categoria pelo sorteio
## ("" se categoria desconhecida). Quem chama decide o
## _rng: gate desligado nem chega aqui, entao a campanha
## nao consome sorteio a mais nem a menos.
static func t25_fala_para(categoria: String,
        sorteio: int) -> String:
    var falas: Array = T25_FALAS_DOMINGO.get(categoria, [])
    if falas.is_empty():
        return ""
    return String(falas[abs(sorteio) % falas.size()])


## T2.5: fala proposta da extra de domingo p/ a visita
## ativa, ou "" (placeholder de sempre). So leitura de
## estado que ja existe; nao cobra, nao resolve, nao
## dispara nada -- o aperto ao atender segue o de sempre.
func _fala_domingo_extra(_id: String,
        profissional: bool) -> String:
    # curto-circuito: gate off/dia util nem le estado
    if not _t25_domingo_ligado() \
            or not _visita_extra_domingo_ativa \
            or profissional or _favor_visita_ativa:
        return ""
    var categoria := t25_categoria_fala(
        _t25_domingo_ligado(), _visita_extra_domingo_ativa,
        profissional, _favor_visita_ativa, {
            "tempo_ativo_s": _tempo_ativo_campanha_s,
            "estresse": float(mae.get("estresse", 0.0)),
            "energia": float(mae.get("energia", 100.0)),
            "beleza": float(mae.get("beleza", 100.0)),
            "organizacao": organizacao(),
            "escalada": domingo_conclusao.escalada})
    if categoria == "":
        return ""
    # id nao entra na escolha: nome/relacao da visita
    # seguem ponto em aberto (sem canonizar quem ela e)
    return t25_fala_para(categoria, _rng.randi())


func _fala_visita() -> void:
    var id: String = _main._visita.npc_id()
    var npc: Node3D = _main._visita.npc_no()
    # K40: e a vizinha do favor (pedido ou retribuicao) --
    # sem cobranca visita_ignorada nem aperto de
    # apresentavel: social nao e cobranca
    if _favor_visita_ativa and id == "visita_f1" \
            and favor_vizinha.estado \
            in ["pedido_na_porta", "retribuicao_na_porta"]:
        _fala_favor_vizinha(npc)
        return
    # atender e fato logico, balao e visual: o corpo do
    # NPC carrega async e a cobranca nao pode depender
    # dele ter spawnado (flaky FECHAMENTO_D_COBRANCAS:
    # conversa antes do spawn nao resolvia e o estado
    # anterior ja tinha avancado, sem retry)
    _registrar_feito("atendeu a visita")
    _resolver_cobranca("visita_ignorada", "visita atendida")
    if npc == null:
        return
    var profissao := id.begins_with("policial") \
        or id.begins_with("bombeiro") \
        or id.begins_with("carteiro") \
        or id.begins_with("faztudo")
    var texto: String
    if profissao:
        texto = cumprimento_hora() + "! Só passei pra falar com você."
    else:
        # T2.5: extra de domingo com gate ligado fala a
        # proposta; "" (gate off/dia util/1a hora) =
        # placeholder de sempre, mesmo sorteio de sempre
        texto = _fala_domingo_extra(id, profissao)
        if texto == "":
            texto = FALAS_VISITA[
                _rng.randi() % FALAS_VISITA.size()]
    _main._fase_a.mostrar_fala(npc, texto, 4.5, 1.95)
    # dominos: beleza/organizacao baixas cobram ao atender
    if mae["beleza"] < 40.0 or organizacao() < 50.0:
        mae["estresse"] = clampf(mae["estresse"] + 4.0, 0.0, 100.0)
        _main._avisar("Atendeu visita sem estar apresentável"
            + "/casa caótica — estresse sobe")


func _atender_telefone() -> void:
    var motivo := _motivo_mae_ocupada_logica()
    if motivo != "" and not _trabalhando():
        _main._avisar(("Não dá pra atender: %s — o telefone "
            + "continua tocando") % motivo)
        return
    if _trabalhando():
        # atender trabalhando custa: levanta e a retomada
        # cobra quando voltar ao PC
        _main._casa.encerrar_trabalho()
        _bloco_interrompido = true
        _main._levantar(true)
        _main._avisar("Levantou do trabalho pra atender — "
            + "retomada cobra depois")
    var tipo := String(_telefone.get("tipo", ""))
    _telefone.clear()
    _main.telefone_tocando(6.0)
    match tipo:
        "cobranca":
            _escolha = {"tipo": "pagar_cobranca", "valor": 50,
                "rotulo": "T — pagar 50 da cobrança · "
                    + "Y — adiar (volta amanhã)"}
            _main._avisar("Cobrança: pagar 50 agora ou adiar?")
        "entrega":
            _main._avisar("Entrega: o carteiro passa na porta")
            if disparar_evento("visita_carteiro"):
                _registrar_feito("atendeu a entrega")
                _resolver_cobranca("entrega",
                    "entrega recebida")
            else:
                # nao resolveu ainda: a cobranca de hoje
                # continua pendente (dedupe) ou nasce p/
                # amanha -- nunca resolve e re-registra junto
                _registrar_cobranca("entrega",
                    "Receber a entrega que ficou pra amanhã",
                    "entrega", "entrega")
                _main._avisar("Respiro/visita ativa — "
                    + "carteiro volta amanhã (ou T confirma "
                    + "a entrega na portaria)")
        "telemarketing":
            mae["estresse"] = clampf(mae["estresse"] + 2.0,
                0.0, 100.0)
            _main._avisar("Telemarketing… desligou. "
                + "Tempo roubado")
        "urgente":
            _bloco_interrompido = false  # K16 sem retomada
            _urgente_estado = "escolha"
            _escolha = {"tipo": "urgente_trabalho",
                "rotulo": "T — aceitar a urgência no PC · "
                    + "Y — agora não dá (sem custo)"}
            _resolver_cobranca("trabalho_telefone",
                "ligação urgente atendida")
            _main._avisar("Trabalho: urgência no PC, "
                + "prêmio de 60 — aceita?")
            _atualizar_celular(true)
        "trabalho":
            _registrar_feito("atendeu a ligação do trabalho")
            _resolver_cobranca("trabalho_telefone",
                "ligação do trabalho atendida")
            _main._avisar("Trabalho: cliente pediu a entrega "
                + "no prazo (tá no celular, em Hoje)")


# ---------- D8: leitura do dia e repeticao ----------

## K38: bloco de conclusao da semana p/ leitura de domingo
## ("" nos outros dias). Sinais so dos sistemas que ja
## existem; fotos = legendas K28 da semana (album no O),
## desenhos = temas K23 com data na semana + total na
## porta. Idempotente no modulo: fechar de novo a mesma
## semana nao soma escalada/historico outra vez.
func _texto_conclusao_domingo() -> String:
    if not semana_rotina.eh_domingo(dia):
        return ""
    var inicio_semana := dia - 6
    var fotos: Array = _ritual_noite.fotos_da_semana(
        inicio_semana, dia) if _ritual_noite \
        and _ritual_noite.has_method("fotos_da_semana") \
        else []
    var desenhos: Array = []
    var desenhos_porta := 0
    if _main._fase_a and _main._fase_a.has_method(
            "tv_danca_desenho"):
        var tv = _main._fase_a.tv_danca_desenho()
        if tv and tv.has_method("desenhos_da_semana"):
            desenhos = tv.desenhos_da_semana(
                inicio_semana, dia)
            desenhos_porta = tv.desenhos().size()
    var resultado: Dictionary = domingo_conclusao.concluir(
        dia, {"estresse": float(mae.get("estresse", 0.0)),
            "dividas": dividas.size(),
            "cobrancas": cobrancas_amanha.size(),
            "organizacao": organizacao(),
            "saldo": saldo,
            "conta_atrasada": bool(
                conta_estado().get("atrasada", false))},
        fotos, desenhos, desenhos_porta)
    return String(resultado.get("texto", ""))


## T3.1: gate efetivo = aprovacao de campanha OU A/B dev
## (F2). Sem os dois, a camada inteira e inerte.
func _t31_ligado() -> bool:
    return escalada_estresse.ligado(_t31_ab_dev)


## T3.1: registra o fechamento na escalada (1x/dia) com
## sinais reais ja existentes e devolve a linha da
## leitura ("" com gate desligado = leitura identica).
## Proxies documentados ate T3.9 existir: comeu/refeicao
## leem fome/sede ao fechar; pausa de verdade le
## descanso_real/banho; alivio imediato ainda nao existe
## (false -- o modulo ja suporta a chave p/ T3.9).
## Conta/trabalho nao entram: trilhas T3.2/T3.3 (T0.3).
func _registrar_escalada_estresse(desabou: bool) -> String:
    if not _t31_ligado():
        return ""
    var resultado: Dictionary = \
        escalada_estresse.registrar_dia(dia, {
            "tempo_ativo_s": _tempo_ativo_campanha_s,
            # desenho 100% hoje = evidencia critica do
            # dia p/ a leitura da escalada; o disparo
            # em si e ao vivo nos 100% (Lukas 2026-12-30)
            "desabou": desabou or _desenho_100_dia == dia,
            "estresse_fecho": float(mae.get(
                "estresse", 0.0)),
            "estresse_acordar": _estresse_acordar_dia,
            "dormiu_no_horario": not desabou
                and hora_min <= 1320.0,
            "dormiu_cedo": not desabou
                and hora_min <= 1290.0,
            "comeu_ok": float(mae.get("fome", 0.0))
                >= 35.0,
            "refeicao_completa": float(mae.get(
                    "fome", 0.0)) >= 50.0
                and float(mae.get("sede", 0.0)) >= 30.0,
            "casa_minima": organizacao() >= 50.0,
            "descanso_ok": descanso_real >= 45.0
                or _banho_descanso_dia > 0.0
                or bool(alivios_estresse.sinais_dia()
                    .get("pausa_verdade", false)),
            "alivio_imediato": bool(
                alivios_estresse.sinais_dia().get(
                    "alivio_imediato", false)),
            "parcial": false,
            "organizacao": organizacao(),
            "dividas": dividas.size()},
            {"dev_forcar": _t31_ab_dev})
    if bool(resultado.get("cruzaria_irreversivel",
            false)) or bool(resultado.get(
            "irreversivel_pronto", false)) \
            or float(mae.get("estresse", 0.0)) >= 100.0:
        # fechou o dia em 100% (ex.: deitada/leitura):
        # final arma p/ o proximo_dia, sem faixa nem
        # domingo segurando (Lukas 2026-12-30)
        _final_pronto["final1"] = true
    return String(resultado.get("texto_leitura", ""))


## T3.2/T3.3: gates efetivos (aprovacao OU A/B dev F2).
func _t32_ligado() -> bool:
    return escalada_financeira.ligado(_t32_t33_ab_dev)


func _t33_ligado() -> bool:
    return escalada_trabalho.ligado(_t32_t33_ab_dev)


## T3.2: registra a conta do dia (K32) na escalada
## financeira; gate desligado = "" e nada muda. Pagar
## pelo celular segue simples; caminho de renda em
## critico sem saldo e promessa do texto -- gate so liga
## com aprovacao do Lukas e entrega alcancavel garantida.
func _registrar_escalada_financeira() -> String:
    if not _t32_ligado():
        return ""
    var resultado: Dictionary = \
        escalada_financeira.registrar_dia(dia, {
            "conta": conta_estado(), "saldo": saldo,
            "tempo_ativo_s": _tempo_ativo_campanha_s,
            "pagou_hoje": _conta_ultima_paga_dia == dia},
            {"dev_forcar": _t32_t33_ab_dev})
    if bool(resultado.get("cruzaria_irreversivel",
            false)) or bool(resultado.get(
            "irreversivel_pronto", false)):
        _final_pronto["final2_conta"] = true
    if bool(resultado.get("caminho_renda_necessario",
            false)):
        # consumidor da garantia: proximo dia util com
        # bloco da manha garantido + teto de expediente
        # o dia todo (entrega alcancavel de verdade);
        # domingo pula p/ segunda (sem trabalho la)
        var alvo := dia + 1
        if semana_rotina.eh_domingo(alvo):
            alvo += 1
        _renda_garantida_dia = alvo
    return String(resultado.get("texto_leitura", ""))


## T3.3: registra os blocos do dia (so bloco_manha/
## bloco_tarde; K16 urgente NUNCA alimenta). Captura
## feita no inicio do _fechar_dia, antes de perder
## pendentes. Fim de semana pausa no modulo.
func _registrar_escalada_trabalho(devidos: int,
        cumpridos: int) -> String:
    if not _t33_ligado():
        return ""
    var cobranca_pendente := false
    for c in cobrancas_amanha:
        if String(c.get("id", "")) in [
                "exp_bloco_manha", "exp_bloco_tarde",
                "trabalho_telefone"]:
            cobranca_pendente = true
    var resultado: Dictionary = \
        escalada_trabalho.registrar_dia(dia, {
            "blocos_devidos": devidos,
            "blocos_cumpridos": cumpridos,
            "blocos_perdidos": devidos - cumpridos,
            "cobranca_trabalho_pendente":
                cobranca_pendente,
            "tempo_ativo_s": _tempo_ativo_campanha_s},
            {"dev_forcar": _t32_t33_ab_dev})
    if bool(resultado.get("cruzaria_irreversivel",
            false)) or bool(resultado.get(
            "irreversivel_pronto", false)):
        _final_pronto["final2_trabalho"] = true
    return String(resultado.get("texto_leitura", ""))


## T3.4: gate efetivo (aprovacao OU A/B dev F2)
func _t34_ligado() -> bool:
    return casa_termometro.ligado(_t34_t35_ab_dev)


## T3.4: avalia a casa no fechamento, depois das
## escaladas; gate desligado = "" e nada muda
func _avaliar_casa_termometro() -> String:
    if not _t34_ligado():
        return ""
    var planta = _main._fase_a.planta_termometro() \
        if _main._fase_a else null
    var ritual := ritual_fechar_casa()
    var resultado: Dictionary = casa_termometro.avaliar(
        dia, {
            "tempo_ativo_s": _tempo_ativo_campanha_s,
            "organizacao": organizacao(),
            "sujeira_por_comodo":
                _main._casa.sujeira_por_comodo()
                if _main._casa else {},
            "divida_por_comodo": divida_por_comodo(),
            "nivel_lixo": _gato_lixo_quebra.nivel_lixo()
                if _gato_lixo_quebra else 0.0,
            "carregando_saco":
                _gato_lixo_quebra.carregando_saco()
                if _gato_lixo_quebra else false,
            "quebra": _gato_lixo_quebra.quebra_atual()
                if _gato_lixo_quebra else "",
            "planta_umidade":
                planta.umidade if planta else 70.0,
            "luzes_acesas": ritual["luzes_acesas"],
            "contexto_fechamento": true,
            "luzes_ao_fechar": _luzes_acesas_ao_fechar,
            "faixa_estresse": escalada_estresse.faixa,
            "faixa_financeira": escalada_financeira.faixa,
            "faixa_trabalho": escalada_trabalho.faixa},
        {"dev_forcar": _t34_t35_ab_dev})
    return String(resultado.get("texto_leitura", ""))


func _fechar_dia(desabou: bool) -> void:
    if estado == "leitura":
        return
    estado = "leitura"
    # T1.2: fechar o dia cancela efeito ativo sem residuo
    _registrar_eventos_inconsistencia(
        motor_inconsistencia.cancelar("fechar_dia"))
    _soltar_colo(false)
    _canal.clear()
    if _trabalhando():
        _main._casa.encerrar_trabalho()
        _bloco_interrompido = true
    # painel de trabalho/menu PC nunca cobre a leitura:
    # fechar o dia trabalhando esconde os dois na hora
    # (o poll do trabalho nao roda em estado leitura)
    _trabalhando_antes = false
    if _trabalho_painel:
        _trabalho_painel.visible = false
    if _main._casa and _main._casa.menu_pc_aberto():
        _main._casa.sair_pc()
    # T3.3: captura blocos devidos/cumpridos ANTES de
    # perder pendentes (perdida tambem conta como devido)
    var _blocos_devidos := 0
    var _blocos_cumpridos := 0
    for e in expectativas:
        if String(e.get("id", "")) in [
                "bloco_manha", "bloco_tarde"]:
            _blocos_devidos += 1
            if String(e.get("estado", "")) == "cumprida":
                _blocos_cumpridos += 1
    # pendente ao fechar nao some de graca: expectativa
    # pendente perde e vira cobranca; telefone/escolha/
    # visita ignorados convertem em cobranca/custo
    for e in expectativas.duplicate():
        if e["estado"] == "pendente":
            _perder_expectativa(e)
    if not _telefone.is_empty():
        var tipo_tel := String(_telefone.get("tipo", ""))
        _telefone.clear()
        match tipo_tel:
            "cobranca":
                _registrar_cobranca("telefone",
                    "Pagar a cobrança do telefone (50)",
                    "cobrança", "telefone", 50)
            "entrega":
                _registrar_cobranca("entrega",
                    "Receber a entrega que ficou pra amanhã",
                    "entrega", "entrega")
            "urgente":
                pass  # K16: expira suave, sem cobranca
            "trabalho":
                _registrar_cobranca("trabalho_telefone",
                    "Retornar a ligação do trabalho",
                    "trabalho", "trabalho_telefone")
            _:
                mae["estresse"] = clampf(
                    mae["estresse"] + 2.0, 0.0, 100.0)
    # K40: favor pendente ao fechar adia sem punir -- a
    # escolha da vizinha NUNCA vira cobranca de telefone
    # e a visita dela nao vira visita_ignorada/estresse
    var favor_na_casa: bool = _favor_visita_ativa and _main._visita \
        and _main._visita.ativo()
    if favor_vizinha.estado in ["pedido_na_porta", "aceito"]:
        favor_vizinha.recusar_ou_ignorar(dia, false)
    elif favor_vizinha.estado == "retribuicao_na_porta":
        favor_vizinha.adiar_retribuicao(dia)
    if not _escolha.is_empty() and String(
            _escolha.get("tipo", "")) == "favor_vizinha":
        _escolha.clear()
    # K16: urgencia pendente expira suave ao fechar
    if _urgente_estado in ["ligando", "escolha", "aceita",
            "aberta"]:
        _registrar_feito(
            "a urgência ficou pra amanhã, sem mágoa")
        if _urgente:
            _urgente.fechar()
        _urgente_estado = "feita"
        _urgente_modulo_estado.clear()
    if not _escolha.is_empty() and String(
            _escolha.get("tipo", "")) == "urgente_trabalho":
        _escolha.clear()
    if not _escolha.is_empty():
        _registrar_cobranca("telefone",
            "Pagar a cobrança do telefone (R$ %d)"
            % int(_escolha.get("valor", 50)),
            "cobrança", "telefone",
            int(_escolha.get("valor", 50)))
        _escolha.clear()
    if _main._visita and _main._visita.ativo() \
            and not favor_na_casa:
        var estado_visita: String = _main._visita.estado()
        if estado_visita == "esperando":
            _registrar_cobranca("visita_ignorada",
                "Visita de ontem ficou na porta", "visita",
                "visita_ignorada")
            mae["estresse"] = clampf(mae["estresse"] + 3.0,
                0.0, 100.0)
        elif estado_visita in ["conversa_porta",
                "conversa_dentro"]:
            # visita em conversa ao fechar: atendida (resolve
            # a cobranca de ontem), com custo/registro da
            # noite interrompida -- nao some de graca
            _registrar_feito(
                "visita ainda em conversa ao fechar o dia")
            _resolver_cobranca("visita_ignorada",
                "visita atendida")
            mae["estresse"] = clampf(mae["estresse"] + 2.0,
                0.0, 100.0)
        else:
            _registrar_feito(
                "visita ainda na casa ao fechar o dia")
            mae["estresse"] = clampf(mae["estresse"] + 2.0,
                0.0, 100.0)
    if _objeto_filho_t > 0.0:
        # objeto na mao do filho ao fechar vira bagunca no
        # chao (divida), com registro -- nao some na noite
        _objeto_filho_t = 0.0
        if _objeto_no:
            _objeto_no.visible = false
        var pos_obj: Vector3 = _filho.global_position
        pos_obj.y = 0.06
        _criar_divida("brinquedo",
            "brinquedo largado no chão", "sala", pos_obj,
            Color(0.35, 0.78, 0.42), Vector3(0.26, 0.12, 0.26))
        _registrar_feito(
            "objeto do filho virou bagunça na noite")
    if desabou:
        mae["estresse"] = clampf(mae["estresse"] + 5.0,
            0.0, 100.0)
    # K37: cafe cobra no sono desta noite (uma vez, ao fechar)
    _energia_amanha_delta -= cobranca_cafe_noite()
    # K35: ritual lido do estado real; a noite, completo
    # alivia e incompleto pesa um pouco (falha suave)
    var ritual := ritual_fechar_casa()
    _ritual_ultimo = ritual.duplicate(true)
    _luzes_acesas_ao_fechar = (ritual["luzes_acesas"]
        as Array).size()  # gancho K32
    # K32: luz acesa ao fechar soma 5/luz ao ciclo do
    # boleto (teto 50); depois de pagar, a de hoje ja
    # conta pro proximo ciclo (o acumulado zerou no ato)
    _conta_luz_acumulada = mini(CONTA_LUZ_TETO,
        _conta_luz_acumulada
        + _luzes_acesas_ao_fechar * CONTA_LUZ_POR_LUZ)
    if hora_min >= HORA_RITUAL:
        if ritual["completo"]:
            mae["estresse"] = clampf(
                mae["estresse"] - 3.0, 0.0, 100.0)
            _registrar_feito("fechou a casa pra noite")
        else:
            mae["estresse"] = clampf(mae["estresse"]
                + minf(2.0 * float(
                    (ritual["faltam"] as Array).size()), 6.0),
                0.0, 100.0)
    if _ritual_noite:
        # K33 roupa do dia na cesta; K24/K18 custo leve
        _ritual_noite.ao_fechar_dia()
    if _banheiro:
        _banheiro.ao_fechar_dia()  # Lista 7
    var pendentes: Array = []
    for d in dividas:
        pendentes.append(String(d["rotulo"]))
    if _pratos_sujos_na_pia() > 0:
        pendentes.append("%d prato(s) na pia"
            % _pratos_sujos_na_pia())
    for c in cobrancas_amanha:
        pendentes.append("cobrança: " + String(c["texto"]))
    var conta_fechar := conta_estado()
    if bool(conta_fechar["ativa"]):
        # K32: boleto aberto/atrasado e pendencia de amanha
        pendentes.append(String(conta_fechar["texto_curto"]))
    if _gato_lixo_quebra:
        for pend in _gato_lixo_quebra.pendentes():
            pendentes.append(String(pend))
    var bom := momento_bom if momento_bom != "" \
        else "um silêncio curto com o gato por perto"
    # resumo com teto: leitura nao estoura o painel
    var feito_resumo := feito_dia.slice(0, 8)
    if feito_dia.size() > 8:
        feito_resumo.append("…e mais %d coisa(s)"
            % (feito_dia.size() - 8))
    var pend_resumo := pendentes.slice(0, 8)
    if pendentes.size() > 8:
        pend_resumo.append("…e mais %d pendência(s)"
            % (pendentes.size() - 8))
    # K38: domingo fecha a semana na propria leitura (sem
    # tela de final); outros dias retornam "" e nada muda
    var conclusao_domingo := _texto_conclusao_domingo()
    # T3.1: registra a escalada com o estresse ja final do
    # fechamento (desabamento/ritual aplicados acima);
    # gate desligado devolve "" e a leitura nao muda
    var escalada_texto := _registrar_escalada_estresse(
        desabou)
    # T3.2/T3.3: trilhas do Final 2 (gates desligados =
    # "" e a leitura nao muda; precedencia T0.3 e T5)
    var escalada_fin_texto := \
        _registrar_escalada_financeira()
    var escalada_trab_texto := \
        _registrar_escalada_trabalho(_blocos_devidos,
            _blocos_cumpridos)
    # T3.4: casa termometro (gate desligado = "")
    var casa_texto := _avaliar_casa_termometro()
    # N15: emocao antes dos numeros -- como foi o dia dela
    # primeiro (momento bom + estado em palavras), feito/
    # pendente e numeros depois, sem apagar informacao
    var como_foi := "Foi um dia pesado, mas ela chegou " \
        + "ao fim dele." if desabou else \
        ("Foi um dia puxado; ela terminou cansada, " \
        + "mas de pé." if float(mae["estresse"]) >= 65.0 \
        else "Foi um dia daqueles — e ela deu conta " \
        + "do que deu.")
    _leitura_atual = "Dia %d (%s) — como foi o dia dela%s\n\n" % [dia,
        semana_rotina.nome(dia),
        " (desabou)" if desabou else ""] \
        + "%s\nMomento bom: %s\n\n" % [como_foi, bom] \
        + "Feito: %s\n\n" % (", ".join(feito_resumo)
            if not feito_resumo.is_empty()
            else "o básico, e olhe lá") \
        + "Pendente/dívida p/ amanhã: %s\n\n" % (
            ", ".join(pend_resumo) if not pend_resumo.is_empty()
            else "nada — casa funcional") \
        + "Como ela está: energia %d · estresse %d · " % [
            int(mae["energia"]), int(mae["estresse"])] \
        + "filho %s · organização da casa %d\n\n" % [
            ["calmo", "sinal de demanda", "pedindo", "em crise"][
                degrau_demanda_filho()], int(organizacao())] \
        + "%s\n%s\n%s\n%s\n%s\n%s\n\n" % [
            _texto_cafe_leitura(),
            _texto_ritual(ritual),
            _texto_conta_leitura(),
            _onda2.texto_leitura() if _onda2 else "",
            _gato_lixo_quebra.texto_leitura()
                if _gato_lixo_quebra else "",
            _ritual_noite.texto_leitura()
                if _ritual_noite else ""] \
        + ("Saldo: R$ %d (conta da casa pelo "
            + "celular) · ") % saldo \
        + "tarefas de trabalho: %d\n\n" % tarefas_dia \
        + (conclusao_domingo + "\n\n"
            if conclusao_domingo != "" else "") \
        + (escalada_texto + "\n\n"
            if escalada_texto != "" else "") \
        + (escalada_fin_texto + "\n\n"
            if escalada_fin_texto != "" else "") \
        + (escalada_trab_texto + "\n\n"
            if escalada_trab_texto != "" else "") \
        + (casa_texto + "\n\n"
            if casa_texto != "" else "") \
        + "Bom o suficiente também é vitória. " \
        + "Enter/T — dormir e começar o dia %d" % (dia + 1)
    _leitura_texto.text = _leitura_atual
    _leitura_painel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    # leitura modal: mundo/relogio congelam atras do painel
    _main._atualizar_congelamento_modal()
    _atualizar_celular(true)
    # Fase E: resumo do dia exportado p/ arquivo (registro
    # do protocolo dos 3 dias) + autosave na leitura; o
    # celular fecha p/ nao cobrir a leitura
    exportar_resumo_dia()
    if _main._fase_a:
        _main._fase_a.definir_celular_visivel(false)
    if _main.get("_save") != null:
        _main._save.autosave_leitura()
    dia_terminou.emit(dia, _leitura_atual)


func leitura_texto() -> String:
    return _leitura_atual


## Fase E (E2): resumo do dia em arquivo user://, um por
## dia, p/ o registro do protocolo dos 3 dias nao depender
## de print. Retorna o caminho ou "".
func exportar_resumo_dia() -> String:
    if _leitura_atual == "":
        return ""
    var caminho := "user://resumo-dia-%d.txt" % dia
    var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
    if arquivo == null:
        return ""
    arquivo.store_string(_leitura_atual + "\n")
    return caminho


## Conclusao Lista 4: arbitragem T0.3 + disparo dos
## finais. Empate no mesmo fechamento: prazo externo
## nomeado vencendo = Final 2; sem prazo = Final 1.
## Porta de entrada aberta p/ os policiais (atras do
## painel de leitura): alterna pelo main e assenta a
## folha na hora (tween da porta congela na pausa).
func _abrir_porta_final2() -> bool:
    var portas = _main.get("_portas")
    if not (portas is Dictionary) \
            or not portas.has("entrada"):
        return false
    var porta: Dictionary = portas["entrada"]
    if not bool(porta.get("aberta", false)):
        if _main.has_method("_alternar_porta"):
            _main._alternar_porta("entrada")
    if bool(porta.get("aberta", false)):
        if porta.get("tween"):
            (porta["tween"] as Tween).kill()
        var pivo = porta.get("pivo")
        if pivo is Node3D:
            (pivo as Node3D).rotation.y = float(
                porta.get("aberto", 0.0))
        return true
    return false


func _disparar_final_pronto() -> bool:
    if _final_pronto.is_empty() or _final_rodando:
        return false
    var tem_f1 := bool(_final_pronto.get("final1", false))
    var origem2 := "conta" if bool(_final_pronto.get(
        "final2_conta", false)) else (
        "trabalho" if bool(_final_pronto.get(
            "final2_trabalho", false)) else "")
    var prazo_externo: bool = origem2 != "" and (
        escalada_financeira.prazo_nomeado_dia > 0
        or escalada_trabalho.faixa >= 3)
    var vai_final2: bool = origem2 != "" and (
        not tem_f1 or prazo_externo)
    _final_pronto.clear()
    var mae_no = _jogador
    var cam = _jogador.camera if _jogador else null
    if vai_final2:
        _final_rodando = true
        memoria_finais.registrar_final(2)
        # encenacao atras do painel de leitura: mae na
        # marca do hall, filho ja invisivel no ponto
        # (virada t=0, sem pop), porta aberta, 2
        # policiais fora, negacao/jornal armados no
        # relogio da cena (manual + sincronizar)
        _travar_cutscene("final2")
        var marcas_pol: Dictionary = \
            _policiais_final2.marcas("A")
        var marcas_vir: Dictionary = \
            _virada_sala_final2.marcas("A")
        if mae_no:
            mae_no.global_position = marcas_pol["mae"]
            var frente: Vector3 = marcas_pol["mae_frente"]
            mae_no.rotation.y = atan2(-frente.x, -frente.z)
            mae_no.velocity = Vector3.ZERO
        _abrir_porta_final2()
        _virada_sala_final2.definir_manual(true)
        var virada_ok: bool = \
            _virada_sala_final2.disparar({
                "gatilho_confirmado": true,
                "variante": "A", "filho": _filho,
                "camera": cam,
                "ao_aplicar_textura_revelacao":
                    func(filho_no) -> bool:
                        return _revelacao_prisao100 \
                            .aplicar_revelacao(
                                null, filho_no)})
        _negacao_mae.definir_manual(true)
        var negacao_ok: bool = _negacao_mae.disparar({
            "gatilho_confirmado": true, "variante": "A",
            "mae": mae_no})
        _folha_jornal_final2.definir_manual(true)
        var jornal_ok: bool = \
            _folha_jornal_final2.disparar({
                "gatilho_confirmado": true,
                "intensidade": 1.0})
        var policiais_ok: bool = \
            _policiais_final2.iniciar({
                "formacao": "A", "mae": mae_no,
                "mae_pos": marcas_pol["mae"],
                "mae_frente": marcas_pol["mae_frente"],
                "flancos": marcas_pol["flancos"],
                "abrir_porta": func() -> bool:
                    return _abrir_porta_final2(),
                "porta_aberta": func() -> bool:
                    return _porta_entrada_aberta()})
        var hooks_rev: Dictionary = \
            _revelacao_prisao100.hooks()
        var ctx2 := {"gatilho_confirmado": true,
            "origem": origem2, "dia": dia,
            "mae": mae_no, "camera": cam,
            "filho": _filho, "lente": _lente_estresse,
            "policiais": _policiais_final2.nos(),
            "modulos_externos": true,
            "confirmados_externos": {
                "policiais": policiais_ok
                    and _policiais_final2.nos().size() >= 2,
                "negacao": negacao_ok,
                "jornal": jornal_ok,
                "virada": virada_ok},
            "camera_sala": marcas_vir["camera"],
            "alvo_sala": marcas_vir["alvo"],
            "ao_aplicar_revelacao":
                hooks_rev.get("ao_aplicar_revelacao"),
            "ao_aplicar_prisao_100":
                hooks_rev.get("ao_aplicar_prisao_100"),
            "ao_revelar_filho": func() -> bool:
                return _virada_sala_final2.revelar(),
            "ao_conduzir_policiais": func() -> bool:
                return _policiais_final2 \
                    .iniciar_conducao(mae_no),
            "ao_sincronizar_cena": func(t: float) -> void:
                _negacao_mae.sincronizar(t)
                _folha_jornal_final2.sincronizar(t)
                _virada_sala_final2.sincronizar(t, cam)}
        var ok2: bool = _saida_final2.preparar_e_disparar(
            ctx2, func() -> bool:
                return _cutscene_final2.disparar(ctx2))
        _leitura_painel.visible = false
        if not ok2:
            _final_rodando = false
            _destravar_cutscene()
            _main._voltar_menu()
        return true
    if tem_f1:
        _final_rodando = true
        memoria_finais.registrar_final(1)
        # trava + mae/filho ALWAYS: a queda (frame 170)
        # nao congela com a arvore pausada da leitura
        _travar_cutscene("final1")
        var ctx1 := {"gatilho_confirmado": true,
            "dia": dia, "mae": mae_no, "camera": cam,
            "lente": _lente_estresse,
            "ao_colapsar_casa": func() -> bool:
                return _casa_destruida_final1.aplicar()}
        var ok1: bool = _saida_final1.preparar_e_disparar(
            ctx1, func() -> bool:
                return _cutscene_final1.disparar(ctx1))
        _leitura_painel.visible = false
        if not ok1:
            _final_rodando = false
            _destravar_cutscene()
            _main._voltar_menu()
        return true
    _leitura_painel.visible = false
    return false


func _ao_final1_terminou(pulada: bool) -> void:
    _destravar_cutscene()
    _saida_final1.concluir_saida(pulada, {
        "ao_voltar_menu": func() -> void:
            _main._voltar_menu()})


func _ao_final2_terminou(pulada: bool) -> void:
    _destravar_cutscene()
    _saida_final2.concluir_saida(pulada, {
        "ao_voltar_menu": func() -> void:
            _main._voltar_menu()})


func _ao_final3_terminou(_pulada: bool) -> void:
    memoria_finais.registrar_final(3)
    # encerrar restaura mae/camera de antes do espelho;
    # destravar devolve input/relogio e a semana segue
    if _cutscene_final3:
        _cutscene_final3.encerrar()
    _destravar_cutscene()
    _continuar_proximo_dia()


func proximo_dia() -> void:
    if estado != "leitura":
        return
    if _disparar_final_pronto():
        return
    # T6.1/T6.2: domingo que segurou encena o espelho
    # antes de virar segunda; ruim so carrega avisos
    if semana_rotina.eh_domingo(dia):
        var decisao: Dictionary = final3_domingo.decidir(
            dia, {"k38_apertada":
                domingo_conclusao.ultima_apertada,
                "faixa_estresse": escalada_estresse.faixa,
                "faixa_financeira":
                    escalada_financeira.faixa,
                "faixa_trabalho": escalada_trabalho.faixa,
                "faixa_casa": casa_termometro.faixa
                    if "faixa" in casa_termometro else 0,
                "final_ruim_ativo": _final_rodando})
        if bool(decisao.get("hook_disparar", false)):
            # mae diante do espelho do banheiro, trava
            # input/relogio, atores ALWAYS (reflexo e
            # piscada nao congelam na pausa da leitura)
            _travar_cutscene("final3")
            if _cutscene_final3.disparar({
                    "gatilho_confirmado": true,
                    "semana": semana_rotina.semana_numero(dia),
                    "ultima_semana_encenada":
                        _final3_semana_encenada,
                    "mae": _jogador,
                    "camera": _jogador.camera
                        if _jogador else null,
                    "espelho": "banheiro",
                    "posicionar_mae": true}):
                _final3_semana_encenada = \
                    semana_rotina.semana_numero(dia)
                _leitura_painel.visible = false
                return
            _destravar_cutscene()
    _continuar_proximo_dia()


func _continuar_proximo_dia() -> void:
    if (_main._pausa and _main._pausa.visible) \
            or (_main._inventario
                and _main._inventario.visible):
        return  # Enter nao avanca com pausa/inventario
    _leitura_painel.visible = false
    if _main._fase_a:
        _main._fase_a.definir_celular_visivel(false)
    estado = "dia"  # sai do modal antes de limpar/comecar
    _main.limpar_estado_para_novo_dia()
    dia += 1
    # K32: sem desconto mensal automatico -- as despesas
    # agora chegam como boleto semanal e ela paga pelo
    # celular (cobrar os dois seria cobrar duas vezes)
    if saldo < 0 and not _cobranca_saldo_ativa:
        # cobra uma vez ate resolver, nao todo dia
        _cobranca_saldo_ativa = true
        _registrar_cobranca("saldo_negativo",
            "Sair do saldo negativo (%d) — trabalhar/pagar"
            % saldo, "cobrança", "saldo_negativo")
    if saldo >= 0:
        _cobranca_saldo_ativa = false
    # divida atravessa: dividas/pratos ficam onde estao
    _comecar_dia(true)
    _main._atualizar_congelamento_modal()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    # K38: domingo anuncia o fechamento da semana; segunda
    # apos semana apertada lembra os avisos que seguem
    var aviso_domingo := domingo_conclusao.aviso_acordar(dia)
    # T3.1: escalada carregada le ao acordar (canal rotina;
    # gate desligado = "" e o aviso nao muda)
    var aviso_escalada := escalada_estresse \
        .aviso_acordar(_t31_ligado())
    var aviso_esc_fin := escalada_financeira \
        .aviso_acordar(_t32_ligado())
    var aviso_esc_trab := escalada_trabalho \
        .aviso_acordar(_t33_ligado())
    var aviso_casa := casa_termometro \
        .aviso_acordar(_t34_ligado())
    _main._avisar(("Dia %d — %s. A dívida de ontem acordou "
        + "com ela") % [dia, hora_texto()]
        + ((" · " + aviso_domingo)
            if aviso_domingo != "" else "")
        + ((" · " + aviso_escalada)
            if aviso_escalada != "" else "")
        + ((" · " + aviso_esc_fin)
            if aviso_esc_fin != "" else "")
        + ((" · " + aviso_esc_trab)
            if aviso_esc_trab != "" else "")
        + ((" · " + aviso_casa)
            if aviso_casa != "" else "")
        + ((" · " + _conta_aviso_manha)
            if _conta_aviso_manha != "" else ""))


func desativar() -> void:
    _soltar_colo(false)
    for d in dividas:
        if is_instance_valid(d["no"]):
            (d["no"] as Node3D).free()
    dividas.clear()
    var grade := _trabalho_painel.get_node_or_null("Caixa/Grade")
    if grade:
        for filho in grade.get_children():
            filho.free()
    ativo = false
    estado = ""
    _leitura_painel.visible = false
    _trabalho_painel.visible = false
    _prompt_logica.visible = false
    _divida_raiz.visible = false
    _gato_extras.visible = false
    if _objeto_no:
        _objeto_no.visible = false
    _jogador.fator_logica = 1.0
    _jogador.sensibilidade_mouse = _sensibilidade_base
    var cam := _jogador.camera as Camera3D
    if cam:
        cam.h_offset = 0.0
        cam.v_offset = 0.0
    Audio.coracao(0.0)
    if _onda2:
        _onda2.forcar_chuva(-1)
    if _ritual_noite:
        _ritual_noite.desativar()
    if _livros:
        _livros.desativar()  # K19: livro da mao some
    if _gato_lixo_quebra:
        _gato_lixo_quebra.desativar()  # K39: luz volta
    if _casa_colapso:
        _casa_colapso.encerrar()  # T3.5 restaura luz
    if _pragas:
        _pragas.encerrar()  # T3.8 some no menu
    _restaurar_sol()
    if _jogador:
        _jogador.congelado_modal = false
    get_tree().paused = false


# ---------- UI: celular, prompt, leitura, trabalho ----------

func _criar_ui() -> void:
    var camada := CanvasLayer.new()
    camada.layer = 4
    add_child(camada)
    _prompt_logica = Label.new()
    _prompt_logica.set_anchors_preset(
        Control.PRESET_CENTER_BOTTOM)
    _prompt_logica.position = Vector2(-320, -238)
    _prompt_logica.size = Vector2(640, 28)
    _prompt_logica.horizontal_alignment = \
        HORIZONTAL_ALIGNMENT_CENTER
    _prompt_logica.add_theme_font_size_override("font_size", 17)
    _prompt_logica.add_theme_color_override("font_color",
        Color(0.75, 0.95, 0.80))
    _prompt_logica.add_theme_color_override("font_shadow_color",
        Color(0, 0, 0, 0.85))
    _prompt_logica.add_theme_constant_override("shadow_offset_x", 2)
    _prompt_logica.add_theme_constant_override("shadow_offset_y", 2)
    _prompt_logica.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _prompt_logica.visible = false
    camada.add_child(_prompt_logica)
    # leitura do dia
    _leitura_painel = PanelContainer.new()
    _leitura_painel.set_anchors_preset(Control.PRESET_CENTER)
    _leitura_painel.position = Vector2(-300, -230)
    _leitura_painel.size = Vector2(600, 460)
    _leitura_painel.visible = false
    var estilo := StyleBoxFlat.new()
    estilo.bg_color = Color(0.13, 0.11, 0.20, 0.96)
    estilo.border_color = Color(0.62, 0.42, 0.90)
    estilo.set_border_width_all(3)
    estilo.set_corner_radius_all(20)
    estilo.set_content_margin_all(22)
    _leitura_painel.add_theme_stylebox_override("panel", estilo)
    camada.add_child(_leitura_painel)
    var caixa_leitura := VBoxContainer.new()
    caixa_leitura.add_theme_constant_override("separation", 8)
    _leitura_painel.add_child(caixa_leitura)
    var rolagem := ScrollContainer.new()
    rolagem.horizontal_scroll_mode = \
        ScrollContainer.SCROLL_MODE_DISABLED
    rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
    caixa_leitura.add_child(rolagem)
    var copiar := Button.new()
    copiar.text = "Copiar resumo do dia"
    copiar.custom_minimum_size = Vector2(0, 40)
    copiar.add_theme_font_size_override("font_size", 15)
    copiar.pressed.connect(func() -> void:
        DisplayServer.clipboard_set(_leitura_atual)
        _main._avisar("Resumo do dia copiado"))
    caixa_leitura.add_child(copiar)
    _leitura_texto = Label.new()
    _leitura_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _leitura_texto.custom_minimum_size = Vector2(540, 0)
    _leitura_texto.size_flags_horizontal = \
        Control.SIZE_EXPAND_FILL
    _leitura_texto.add_theme_font_size_override("font_size", 18)
    _leitura_texto.add_theme_color_override("font_color",
        Color(0.96, 0.94, 1.0))
    rolagem.add_child(_leitura_texto)
    # trabalho: cartoes de cores/grupos
    _trabalho_painel = PanelContainer.new()
    _trabalho_painel.set_anchors_preset(Control.PRESET_CENTER)
    _trabalho_painel.position = Vector2(-330, -240)
    _trabalho_painel.size = Vector2(660, 480)
    _trabalho_painel.visible = false
    var estilo2 := StyleBoxFlat.new()
    estilo2.bg_color = Color(0.10, 0.13, 0.22, 0.96)
    estilo2.border_color = Color(0.35, 0.70, 0.98)
    estilo2.set_border_width_all(3)
    estilo2.set_corner_radius_all(18)
    estilo2.set_content_margin_all(18)
    _trabalho_painel.add_theme_stylebox_override("panel", estilo2)
    camada.add_child(_trabalho_painel)
    var caixa := VBoxContainer.new()
    caixa.name = "Caixa"
    caixa.add_theme_constant_override("separation", 10)
    _trabalho_painel.add_child(caixa)
    _trabalho_info = Label.new()
    _trabalho_info.add_theme_font_size_override("font_size", 17)
    _trabalho_info.add_theme_color_override("font_color",
        Color(0.92, 0.95, 1.0))
    caixa.add_child(_trabalho_info)
    var grade := GridContainer.new()
    grade.name = "Grade"
    grade.columns = 3
    grade.add_theme_constant_override("h_separation", 8)
    grade.add_theme_constant_override("v_separation", 8)
    caixa.add_child(grade)
    for g in 3:
        var botao := Button.new()
        botao.text = "%d · Grupo %s" % [7 + g, GRUPOS_TRABALHO[g]]
        botao.custom_minimum_size = Vector2(0, 46)
        botao.add_theme_font_size_override("font_size", 18)
        var grupo := g
        botao.pressed.connect(func() -> void: _agrupar(grupo))
        caixa.add_child(botao)
    # K16: minigame urgente (UI 2D, 0 tris) sobre o painel
    _urgente = TrabalhoUrgenteMod.new()
    _urgente.name = "TrabalhoUrgente"
    camada.add_child(_urgente)
    _urgente.concluido.connect(_urgente_concluido)
    _urgente.prazo_estourado.connect(_urgente_prazo)
    _urgente.cancelado.connect(_urgente_cancelado)


func _criar_extras_casa() -> void:
    _divida_raiz = Node3D.new()
    _divida_raiz.name = "DividasFaseD"
    _divida_raiz.visible = false
    add_child(_divida_raiz)
    _gato_extras = Node3D.new()
    _gato_extras.name = "GatoExtrasFaseD"
    _gato_extras.visible = false
    add_child(_gato_extras)
    # K11: a agua do gato e a tigela da Fase A no fim do
    # corredor (nivel por definir_agua_gato); a caixa azul
    # antiga duplicava a tigela e fecharia a passagem.
    # _agua_gato_no fica como marcador invisivel (API/testes).
    var agua: Node3D = _main._fase_a.item(
        "tigela_agua_gato")["no"]
    _agua_gato_no = _caixa_extra(
        agua.global_position + Vector3(0.0, 0.04, 0.0),
        Vector3(0.20, 0.02, 0.20), Color(0.35, 0.65, 0.98))
    _agua_gato_no.visible = false
    _main._fase_a.definir_agua_gato(
        float(gato_nec.get("agua", 60.0)) / 100.0)
    # Ajuste 1: caixa do gato sem texto flutuando sobre ela.
    # K2: era x 7,35 e a caixa (0,52 de largura) atravessava
    # a parede banheiro/quarto_2 (face x 7,42) em ~11 cm,
    # sobrando lasca visivel no quarto_2. x 7,12 encosta sem
    # atravessar (borda leste em 7,38).
    _caixa_gato_no = _caixa_extra(Vector3(7.12, 0.06, -2.75),
        Vector3(0.52, 0.12, 0.40), Color(0.72, 0.62, 0.48))
    _objeto_no = _caixa_extra(Vector3.ZERO,
        Vector3(0.22, 0.22, 0.22), Color(0.95, 0.55, 0.20))
    _objeto_no.visible = false


func _caixa_extra(pos: Vector3, tamanho: Vector3,
        cor: Color) -> MeshInstance3D:
    var no := MeshInstance3D.new()
    var malha := BoxMesh.new()
    malha.size = tamanho
    no.mesh = malha
    var mat := StandardMaterial3D.new()
    mat.albedo_color = cor
    mat.roughness = 0.85
    no.material_override = mat
    no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    no.position = pos
    _gato_extras.add_child(no)
    return no


func _atualizar_celular(forcar := false) -> void:
    if not ativo or not _main._fase_a:
        return
    # HUD nova: relogio em pilula, badge de critica e painel
    # de status precisam de dado mesmo com o celular fechado.
    # Throttle continua: no maximo 4x/s e so se algo mudou
    # (assinatura com as 9 barras).
    if not forcar and _celular_t < 0.25:
        return
    _celular_t = 0.0
    # N07: Agora = uma prioridade so (prazo mais perto);
    # Hoje = outras expectativas; Casa = avisos/compras.
    # Urgencia/telefone/conta atrasada tomam o Agora e a
    # expectativa desce pra Hoje (ver _montar_objetivos).
    var agora: Array = []
    var hoje: Array = []
    var casa_lista: Array = []
    var visiveis := expectativas_visiveis()
    for i in visiveis.size():
        var e: Dictionary = visiveis[i]
        var linha := "%s (até %02d:%02d)" % [e["texto"],
            int(float(e["prazo"])) / 60,
            int(float(e["prazo"])) % 60]
        if i == 0:
            agora.append(linha)
        else:
            hoje.append(linha)
    # K17: soneca/sonolencia na lista da casa (sem barra nova)
    if _soneca_ativa:
        casa_lista.insert(0, "Soneca da tarde — ele dorme "
            + "até %02d:%02d" % [int(_soneca_ate_min) / 60,
            int(_soneca_ate_min) % 60])
    elif _sonolento_tarde():
        casa_lista.insert(0, "Ele está sonolento — soneca "
            + "da tarde chegando")
    if hora_min >= HORA_RITUAL and estado == "dia":
        var ritual := ritual_fechar_casa()
        hoje.insert(0, "Fechar a casa: tudo certo ✓"
            if ritual["completo"] else
            "Fechar a casa — falta: %s" % ", ".join(
                ritual["faltam"]))
    if not _telefone.is_empty():
        hoje.append_array(agora)
        agora = ["Telefone tocando — atenda no telefone"]
    var urgente_texto := _texto_urgente_celular()  # K16
    if urgente_texto != "":
        hoje.append_array(agora)
        agora = [urgente_texto]
    # K31: o que acabou aparece no celular (lista derivada
    # do estoque; no Mercadao ela marca o que ja pegou)
    var lista_texto := ""
    if _onda2:
        lista_texto = _onda2.texto_lista_celular()
    if lista_texto != "":
        casa_lista.insert(0, lista_texto)
    # K34/K39: lixo cheirando/quebra no celular (sem HUD nova)
    if _gato_lixo_quebra:
        var lixo_texto: String = \
            _gato_lixo_quebra.texto_celular()
        if lixo_texto != "":
            casa_lista.insert(0, lixo_texto)
            lista_texto += "|" + lixo_texto
    # K24/K18: ritual da noite no celular (sem HUD nova)
    if _ritual_noite:
        var ritual_texto: String = \
            _ritual_noite.texto_celular()
        if ritual_texto != "":
            casa_lista.insert(0, ritual_texto)
            lista_texto += "|" + ritual_texto \
                + _ritual_noite.assinatura()
    # K19: livro fora do armario lembra no celular
    if _livros:
        var livro_texto: String = _livros.texto_celular()
        if livro_texto != "":
            casa_lista.insert(0, livro_texto)
            lista_texto += "|" + livro_texto \
                + _livros.assinatura()
    # K32: boleto aberto no topo da lista da casa do
    # celular (atrasada com destaque textual no texto_curto)
    var conta_celular := conta_estado()
    if bool(conta_celular["ativa"]):
        if bool(conta_celular.get("atrasada", false)):
            hoje.append_array(agora)
            agora = [String(conta_celular["texto_curto"])]
        else:
            hoje.insert(0,
                String(conta_celular["texto_curto"]))
    # K38: domingo anuncia a conclusao da noite; semana
    # seguinte mostra o aviso carregado (sem HUD nova --
    # entra na lista da casa e na assinatura via objetivos)
    var domingo_celular := domingo_conclusao \
        .texto_celular(dia)
    if domingo_celular != "":
        casa_lista.insert(0, domingo_celular)
    # T3.1: aviso persistente da escalada na lista da casa
    # (canal celular; gate desligado = "" sempre)
    var escalada_celular := escalada_estresse \
        .texto_celular(_t31_ligado())
    if escalada_celular != "":
        casa_lista.insert(0, escalada_celular)
    # T3.2/T3.3: avisos persistentes (gate desligado = "")
    var esc_fin_celular := escalada_financeira \
        .texto_celular(_t32_ligado())
    if esc_fin_celular != "":
        casa_lista.insert(0, esc_fin_celular)
    var esc_trab_celular := escalada_trabalho \
        .texto_celular(_t33_ligado())
    if esc_trab_celular != "":
        casa_lista.insert(0, esc_trab_celular)
    # T3.4: leitura da casa no celular (gate off = "")
    var casa_celular := casa_termometro \
        .texto_celular(_t34_ligado())
    if casa_celular != "":
        casa_lista.insert(0, casa_celular)
    # N06: saldo ja mora no rodape do celular; a conta do
    # pacote inicial (que saiu da 1a mensagem) fica nesta
    # linha do dia 1, no fim da lista p/ nao empurrar o
    # cafe do filho nem redesenhar o celular (N07/N08 fora)
    if dia == 1:
        casa_lista.append(("Contas do pacote inicial "
            + "pagas: -R$ %d · saldo R$ %d")
            % [DESPESAS_MES, saldo])
    var objetivos: Array = []
    for linha in agora.slice(0, 1):
        objetivos.append("[agora] " + String(linha))
    for linha in agora.slice(1):
        objetivos.append("[hoje] " + String(linha))
    for linha in hoje:
        objetivos.append("[hoje] " + String(linha))
    for linha in casa_lista:
        objetivos.append("[casa] " + String(linha))
    var assinatura := hora_texto() + "|" + str(saldo) \
        + "|" + "|".join(objetivos) + "|" + lista_texto \
        + "|" + conta_assinatura() \
        + "|%d%d%d%d%d%d%d%d%d%d" % [int(mae["energia"]),
            int(mae["fome"]), int(mae["sede"]),
            int(mae["higiene"]), int(mae["banheiro"]),
            int(mae["beleza"]), int(mae["estresse"]),
            int(organizacao()),
            int(demanda_filho()["valor"]),
            int(gato_nec["comida"])]
    if not forcar and assinatura == _celular_assinatura:
        return
    _celular_assinatura = assinatura
    var bem_filho := clampf(100.0
        - float(demanda_filho()["valor"]), 0.0, 100.0)
    var bem_gato := clampf((gato_nec["comida"]
        + gato_nec["agua"] + (100.0 - gato_nec["caixa"])) / 3.0,
        0.0, 100.0)
    _main._fase_a.definir_celular_dados(hora_texto(),
        "Dia %d · %s · %s%s" % [dia,
            semana_rotina.rotulo(dia), fase_atual(),
            " · chuva lá fora" if _onda2
                and _onda2.chuva_ativa() else ""],
        {"Energia": mae["energia"], "Fome": mae["fome"],
            "Sede": mae["sede"], "Higiene": mae["higiene"],
            "Banheiro": 100.0 - mae["banheiro"],
            "Beleza": mae["beleza"], "Estresse": mae["estresse"],
            "Filho": bem_filho, "Gato": bem_gato},
        objetivos,  # lista completa: celular rola (HUD nova)
        "Saldo: R$ %d · organização da casa %d"
            % [saldo, int(organizacao())])


func _atualizar_prompt_logica() -> void:
    if estado == "leitura":
        _prompt_logica.text = "Enter/T — dormir e começar " \
            + "o próximo dia"
        _prompt_logica.visible = true
        return
    if not _canal.is_empty():
        _prompt_logica.text = "%s… %.0f s" % [
            _canal["rotulo"], ceilf(float(_canal["restante"]))]
        _prompt_logica.visible = true
        return
    var acao := _acao_contextual()
    _prompt_logica.text = String(acao.get("rotulo", ""))
    _prompt_logica.visible = not acao.is_empty()


func _unhandled_input(event: InputEvent) -> void:
    if not ativo:
        return
    if not (event is InputEventKey and event.pressed
            and not event.echo):
        return
    var codigo := (event as InputEventKey).keycode
    if estado == "leitura":
        if codigo in [KEY_ENTER, KEY_KP_ENTER, KEY_T]:
            if (_main._pausa and _main._pausa.visible) \
                    or (_main._inventario
                        and _main._inventario.visible):
                _main._avisar("Fecha a pausa/inventário "
                    + "antes de dormir")
                return
            proximo_dia()
        return
    if _main._pausa and _main._pausa.visible:
        return  # nada funciona na pausa, nem [dev]
    if (_main._inventario and _main._inventario.visible) \
            or (_main._casa and _main._casa.menu_pc_aberto()):
        return  # T/Y/B/F8/G nao vazam por inventario/menu PC
    if _main.get("_celular_interativo"):
        return  # Fase E: celular aberto pelo C = maos nele
    if codigo == KEY_F2:
        # T3.1 A/B dev: liga/desliga a escalada de estresse
        # proposta (campanha segue inerte sem aprovacao do
        # Lukas; fora do save; Final 1 nunca dispara)
        if not _main._dev_habilitado():
            return
        _t31_ab_dev = not _t31_ab_dev
        _t32_t33_ab_dev = _t31_ab_dev
        _t34_t35_ab_dev = _t31_ab_dev
        _t38_t39_ab_dev = _t31_ab_dev
        _t41_t42_ab_dev = _t31_ab_dev
        if _casa_destruida_final1:
            _casa_destruida_final1.definir_dev(
                _t41_t42_ab_dev)
            if not _t41_t42_ab_dev:
                _casa_destruida_final1.restaurar()
        if _casa_colapso:
            _casa_colapso.definir_dev(_t34_t35_ab_dev)
        if _pragas:
            _pragas.definir_dev(_t38_t39_ab_dev)
        alivios_estresse.definir_dev(_t38_t39_ab_dev)
        _main._avisar("[dev F2] escaladas T3.1-T4.2 "
            + "A/B: " + ("ligado (proposta, faixas %d/%d/%d)"
                % [escalada_estresse.faixa,
                    escalada_financeira.faixa,
                    escalada_trabalho.faixa]
                if _t31_ab_dev else "desligado"))
        _atualizar_celular(true)
        return
    if codigo == KEY_F5:
        # T2.5 A/B dev: liga/desliga a fala proposta da
        # visita extra de domingo (campanha segue inerte
        # sem aprovacao do Lukas; fora do save)
        if not _main._dev_habilitado():
            return
        _t25_domingo_ab_dev = not _t25_domingo_ab_dev
        _main._avisar("[dev F5] visita domingo T2.5 A/B: "
            + ("ligado (proposta)" if _t25_domingo_ab_dev
                else "desligado"))
        return
    if codigo == KEY_F8:
        if not _main._dev_habilitado():
            return
        avancar_minutos_jogo(60.0)
        _main._avisar("[dev F8] %s — %s"
            % [hora_texto(), fase_atual()])
        return
    if codigo == KEY_F7:
        # A/B dev: gira os desconfortos encenados (gato
        # aprovado + 2-4 aguardando aprovacao um a um)
        # pelo mesmo registrador (respeita bloqueio/
        # um-por-vez/intensidade). So avanca no ciclo se
        # encenou -- recusado (ex.: objeto em vista,
        # musica parada) repete no proximo F7.
        if not _main._dev_habilitado():
            return
        var ids_f7 := ["gato_encarando",
            "som_outro_comodo", "musica_corta",
            "objeto_duplicado", "utensilio_flutua",
            "porta_nao_fecha"]
        var id_f7: String = ids_f7[
            _f7_indice % ids_f7.size()]
        var ctx_f7 := _contexto_inconsistencia()
        # tigela vazia/gato indisponivel sao travas do
        # gato, nao dos itens 2-4 (so neste caminho dev)
        if id_f7 != "gato_encarando" and String(
                ctx_f7.get("motivo_bloqueio", "")) in [
                "tigela_vazia", "gato_indisponivel"]:
            ctx_f7["bloqueado"] = false
            ctx_f7["motivo_bloqueio"] = ""
        _registrar_eventos_inconsistencia(
            motor_inconsistencia.forcar_para_teste(
                id_f7, ctx_f7))
        var ultimo: Dictionary = \
            _inconsistencia_ultimo_evento
        if String(ultimo.get("tipo", "")) == "iniciou" \
                and String(ultimo.get("id", "")) == id_f7:
            _f7_indice = (_f7_indice + 1) % 4
            _main._avisar("[dev F7] %s (A/B desconforto)"
                % id_f7)
        else:
            _main._avisar(
                "[dev F7] %s nao encenou (bloqueio/vista)"
                % id_f7)
        return
    if codigo == KEY_F6:
        # T1.4 A/B dev: intensidade da lente 1 -> 0,5 -> 0
        if not _main._dev_habilitado() \
                or not OS.is_debug_build() \
                or not _lente_estresse:
            return
        var atual := float(_lente_estresse.estado().get(
            "intensidade", 1.0))
        var prox := 0.5 if atual >= 1.0 else \
            (0.0 if atual > 0.0 else 1.0)
        _lente_estresse.definir_intensidade(prox)
        _main._avisar("[dev F6] lente estresse: %s" % prox)
        return
    if codigo == KEY_G and _trabalhando() \
            and _main._sentado_em == "":
        _main._casa.encerrar_trabalho()
        _main._avisar("Parou de trabalhar — progresso "
            + "guardado, E no PC retoma (cobra retomada)")
        return
    if codigo == KEY_T:
        _tecla_t()
    elif codigo == KEY_Y:
        if not _canal.is_empty():
            _main._avisar("Já está %s — espera ou move "
                % _canal["rotulo"] + "pra interromper")
        elif not _escolha.is_empty() and String(
                _escolha.get("tipo", "")) == "urgente_trabalho":
            _escolha.clear()
            _urgente_estado = "feita"  # recusar: custo zero
            _main._avisar("“Agora não dá” — sem custo, "
                + "o trabalho tenta outro dia")
            _atualizar_celular(true)
        elif not _escolha.is_empty() and String(
                _escolha.get("tipo", "")) == "favor_vizinha":
            # K40: recusar so adia, zero punicao
            _escolha.clear()
            favor_vizinha.recusar_ou_ignorar(dia, true)
            _main._avisar("“Tudo bem, vizinha!” "
                + "— ela tenta outro dia")
        elif not _escolha.is_empty():
            _registrar_cobranca("telefone",
                "Pagar a cobrança do telefone (R$ %d)"
                % int(_escolha.get("valor", 50)),
                "cobrança", "telefone",
                int(_escolha.get("valor", 50)))
            mae["estresse"] = clampf(mae["estresse"] + 3.0,
                0.0, 100.0)
            _escolha.clear()
            _main._avisar("Adiou a cobrança — volta amanhã")
        elif _ritual_noite \
                and _ritual_noite.quer_trocar_livro():
            # K18: Y junto da cama a noite troca o livro
            _ritual_noite.trocar_livro()
        elif _livros and _livros.quer_trocar_livro():
            # K19: Y perto do armario troca a cor
            _livros.trocar_livro()
        else:
            _chamar_filho()
    elif codigo == KEY_X:
        # K28: foto no celular (captura reduzida + album)
        if _ritual_noite:
            _ritual_noite.tirar_foto()
    elif codigo == KEY_O:
        # K28: album dos dias na HUD
        if _ritual_noite:
            _ritual_noite.alternar_album()
    elif codigo == KEY_B:
        if not _canal.is_empty():
            _main._avisar("Já está %s — espera ou move "
                % _canal["rotulo"] + "pra interromper")
        else:
            _dar_objeto()
    elif codigo == KEY_N:
        if not _canal.is_empty():
            _main._avisar("Já está %s — espera ou move "
                % _canal["rotulo"] + "pra interromper")
        else:
            _repreender_filho()
    elif codigo == KEY_P:
        if not _canal.is_empty():
            _main._avisar("Já está %s — espera ou move "
                % _canal["rotulo"] + "pra interromper")
        else:
            _incentivar_filho()


func _tecla_t() -> void:
    if not _canal.is_empty():
        _main._avisar(("Já está %s — espera terminar ou move "
            + "pra interromper") % _canal["rotulo"])
        return
    if not _escolha.is_empty() and String(
            _escolha.get("tipo", "")) == "urgente_trabalho":
        _escolha.clear()
        _urgente_estado = "aceita"
        _bloco_interrompido = false
        _main._avisar("Urgência aceita — E no PC pra "
            + "apagar as luzes antes do prazo")
        _atualizar_celular(true)
        return
    if not _escolha.is_empty() and String(
            _escolha.get("tipo", "")) == "favor_vizinha":
        # K40: canal curto = pegar e entregar o acucar;
        # se nao der pra comecar, a escolha fica de pe
        if _iniciar_canal("favor_acucar",
                "emprestando o açúcar",
                FavorVizinha.CANAL_ACUCAR_SEG):
            favor_vizinha.aceitar()
            _escolha.clear()
        return
    if not _escolha.is_empty():
        saldo -= int(_escolha.get("valor", 50))
        _registrar_feito("pagou a cobrança")
        _escolha.clear()
        _resolver_cobranca("telefone", "cobrança paga")
        _main._avisar("Pagou a cobrança — saldo R$ %d%s"
            % [saldo, " (negativo: pressão, não game over)"
                if saldo < 0 else ""])
        _atualizar_celular(true)
        return
    var acao := _acao_contextual()
    match String(acao.get("tipo", "")):
        "telefone", "telefone_bloqueado":
            _atender_telefone()
        "info":
            _main._avisar(String(acao["rotulo"]))
        "soltar_colo":
            _soltar_colo()
        "retorno_cobranca":
            if String(acao.get("id", "")) == "telefone":
                var valor := maxi(int(acao.get("valor", 50)), 1)
                saldo -= valor
                _registrar_feito("pagou a cobrança")
                _resolver_cobranca("telefone",
                    "cobrança paga pelo celular")
                _main._avisar(("Pagou a cobrança pelo "
                    + "celular — saldo R$ %d") % saldo)
                _atualizar_celular(true)
            else:
                _iniciar_canal("retorno_cobranca",
                    String(acao["rotulo"]).trim_prefix("T — "),
                    3.0, String(acao.get("id", "")))
        "trancar_porta":
            _porta_trancada = not _porta_trancada
            if _porta_trancada:
                _registrar_feito("trancou a porta")
                _main._avisar("Porta trancada — casa "
                    + "fechando pra noite")
            else:
                _main._avisar("Porta destrancada")
        "colo":
            _pegar_colo()
        "atender_filho":
            _iniciar_canal("atender_filho",
                "atendendo o filho", 5.0)
        "dormir_filho":
            _iniciar_canal("dormir_filho",
                "colocando o filho pra dormir", 6.0)
        "divida":
            _iniciar_canal("divida", "resolvendo a dívida",
                4.0, String(acao["id"]))
        "lavar_pratos":
            _iniciar_canal("lavar_pratos", "lavando pratos", 8.0)
        "agua_gato":
            _iniciar_canal("agua_gato", "enchendo a água", 3.0)
        "regar_planta":
            _iniciar_canal("regar_planta", "regando a planta",
                4.0)
        "caixa_gato":
            _iniciar_canal("caixa_gato", "limpando a caixa", 5.0)
        "tempo_dela":
            _iniciar_canal("tempo_dela",
                String(acao["rotulo"]).trim_prefix(
                    "T — tempo dela: ").split(" (")[0],
                _onda2.DURACAO_TEMPO_DELA,
                String(acao.get("id", "")))
        "pegar_lixo":
            _iniciar_canal("pegar_lixo",
                "amarrando o saco de lixo", 3.0)
        "jogar_lixo":
            _iniciar_canal("jogar_lixo",
                "jogando o lixo fora", 2.0)
        "consertar_quebra":
            _iniciar_canal("consertar_quebra",
                "consertando você mesma",
                _gato_lixo_quebra.DURACAO_CONSERTO)
        "chamar_faztudo":
            _iniciar_canal("chamar_faztudo",
                "chamando o faz-tudo pelo interfone", 3.0)
        "banheiro_passo":
            # Lista 7: passo instantaneo conclui na hora;
            # passo com gesto vira canal curto do passo
            if float(acao.get("duracao", 0.0)) <= 0.0:
                if _banheiro:
                    _banheiro.concluir_passo(
                        String(acao.get("id", "")))
                    _atualizar_prompt_logica()
            else:
                _iniciar_canal("banheiro_passo",
                    String(acao["rotulo"]).trim_prefix(
                        "T — ").split(" (")[0],
                    float(acao.get("duracao", 4.0)),
                    String(acao.get("id", "")))
        "banho_filho", "dentes_filho", "historia", \
                "lavar_roupa":
            if String(acao.get("id", "")).begins_with(
                    "passo:"):
                # Lista 7: banho/dentes dele passo a passo
                # (tipo do prompt segue o do K24)
                if float(acao.get("duracao", 0.0)) <= 0.0:
                    if _banheiro:
                        _banheiro.concluir_passo(
                            String(acao.get("id", "")))
                        _atualizar_prompt_logica()
                else:
                    _iniciar_canal("banheiro_passo",
                        String(acao["rotulo"]).trim_prefix(
                            "T — ").split(" (")[0],
                        float(acao.get("duracao", 4.0)),
                        String(acao.get("id", "")))
                return
            var rotulos_canal := {
                "banho_filho": "dando banho nele",
                "dentes_filho": "escovando os dentes dele",
                "historia": "lendo história na cama",
                "lavar_roupa": "lavando a roupa da cesta"}
            _iniciar_canal(String(acao["tipo"]),
                String(rotulos_canal[acao["tipo"]]),
                float(acao.get("duracao", 10.0)),
                String(acao.get("id", "")))
        "pegar_livro", "guardar_livro", "pegar_cabeceira":
            var rotulos_livro := {
                "pegar_livro": "pegando o livro do armário",
                "guardar_livro": "guardando o livro",
                "pegar_cabeceira":
                    "pegando o livro da cabeceira"}
            _iniciar_canal(String(acao["tipo"]),
                String(rotulos_livro[acao["tipo"]]),
                float(acao.get("duracao", 2.0)),
                String(acao.get("id", "")))
        "beber_cafe":
            _iniciar_canal("beber_cafe", "bebendo o café",
                3.0)
        "beber_agua":
            # Ajuste 5: rede de seguranca alem do prompt --
            # pia da cozinha + copo limpo e vazio na mao
            var motivo_agua: String = _main._rotina.motivo_agua_copo() \
                if _main._rotina else \
                "Água só com copo limpo na mão"
            if not _perto(POS_PIA_COZINHA, 1.4):
                _main._avisar("Água só na pia da cozinha, "
                    + "com copo limpo na mão")
            elif motivo_agua != "":
                _main._avisar(motivo_agua)
            elif mae["sede"] > 90.0:
                _main._avisar("Já bebeu água — sem sede")
            else:
                _iniciar_canal("beber_agua", "bebendo água",
                    3.0)


func medidas() -> Dictionary:
    var tris := 0
    var pilha: Array = [_divida_raiz, _gato_extras]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D and (no as MeshInstance3D).mesh:
            tris += 12
        pilha.append_array(no.get_children())
    if _ritual_noite:
        tris += int(_ritual_noite.medidas()["tris_props"])
    if _livros:
        tris += int(_livros.medidas()["tris"])  # K19
    if _banheiro:
        tris += int(_banheiro.medidas()["tris_props"])
    return {"triangulos": tris, "dividas": dividas.size()}



# ---------- Fase E: estado p/ save da campanha ----------
## Tudo que a logica guarda entre dias/sessoes: dia, hora,
## necessidades mae/filho/gato, saldo, expectativas (com
## dono/prazo/estado), cobrancas de amanha, divida por
## comodo (tipo/rotulo/posicao/cor/tamanho -- o no visual e
## recriado, nunca duplicado), feito do dia, momento bom,
## trabalho (tarefas, cartoes, teto por hora, retomada) e
## os tetos/cooldowns anti-farm do dia. Transientes NAO
## salvam (save recusa antes): telefone tocando, escolha,
## visita, colo, canal em andamento. Cooldowns salvam o
## RESTANTE em segundos, nao o relogio absoluto.
func estado_save() -> Dictionary:
    var dividas_salvas: Array = []
    for d in dividas:
        var no: MeshInstance3D = d["no"]
        var tamanho := Vector3(0.3, 0.12, 0.3)
        var cor := Color(0.9, 0.6, 0.3)
        if no and no.mesh is BoxMesh:
            tamanho = (no.mesh as BoxMesh).size
        if no and no.material_override is StandardMaterial3D:
            cor = (no.material_override
                as StandardMaterial3D).albedo_color
        var pos: Vector3 = d["pos"]
        dividas_salvas.append({
            "id": String(d["id"]), "tipo": String(d["tipo"]),
            "rotulo": String(d["rotulo"]),
            "comodo": String(d["comodo"]),
            "pos": [pos.x, pos.y, pos.z],
            "yaw": no.rotation.y if no else 0.0,
            "cor": [cor.r, cor.g, cor.b],
            "tamanho": [tamanho.x, tamanho.y, tamanho.z]})
    var trabalho_hora := {}
    for hora in _trabalho_hora:
        trabalho_hora[str(int(hora))] = int(
            _trabalho_hora[hora])
    var cooldowns := {}
    for nome in _cooldowns:
        var restante := float(_cooldowns[nome]) - _tempo_real
        if restante > 0.0:
            cooldowns[nome] = restante
    var disparadas := {}
    for id in _cobranca_disparada_dia:
        disparadas[id] = int(_cobranca_disparada_dia[id])
    return {
        "dia": dia, "hora_min": hora_min, "estado": estado,
        "mae": mae.duplicate(), "filho_nec": filho_nec.duplicate(),
        "gato_nec": gato_nec.duplicate(), "saldo": saldo,
        "expectativas": expectativas.duplicate(true),
        "cobrancas_amanha": cobrancas_amanha.duplicate(true),
        "dividas": dividas_salvas, "divida_seq": _divida_seq,
        "feito_dia": feito_dia.duplicate(),
        "momento_bom": momento_bom, "tarefas_dia": tarefas_dia,
        "descanso_real": descanso_real,
        "leitura_atual": _leitura_atual, "desabou": _desabou,
        "energia_amanha_delta": _energia_amanha_delta,
        "cobranca_saldo_ativa": _cobranca_saldo_ativa,
        "estresse_critico_min": _estresse_critico_min,
        "cafe_dia": _cafe_dia,
        "cafe_segura_ate_min": _cafe_segura_ate_min,
        "cafe_ultimo_min": _cafe_ultimo_min,
        "bocejos_dia": _bocejos_dia,
        "proximo_bocejo_min": _proximo_bocejo_min,
        "porta_trancada": _porta_trancada,
        "luzes_acesas_ao_fechar": _luzes_acesas_ao_fechar,
        # K32: boleto atual + luz do ciclo + avisos dados
        "conta_casa": {
            "chegada_dia": _conta_chegada_dia,
            "vencimento_dia": _conta_vencimento_dia,
            "luz_acumulada": _conta_luz_acumulada,
            "ultima_paga_dia": _conta_ultima_paga_dia,
            "ultima_paga_total": _conta_ultima_paga_total,
            "aviso_chegada_venc": _conta_aviso_chegada_venc,
            "aviso_vencimento_venc":
                _conta_aviso_vencimento_venc,
            "aviso_atraso_dia": _conta_aviso_atraso_dia},
        "ritual_ultimo": _ritual_ultimo.duplicate(true),
        "devolucoes_dia": _devolucoes_dia,
        "chuveiro_alivio": _chuveiro_alivio,
        "banho_descanso_dia": _banho_descanso_dia,
        "gato_bancada_vezes": _gato_bancada_vezes,
        "filho_dorme_ate_min": _filho_dorme_ate_min,
        "evento_timer": _evento_timer, "respiro_t": _respiro_t,
        "cartoes": _cartoes_ui.duplicate(true),
        "cartao_sel": _cartao_sel,
        "bloco_interrompido": _bloco_interrompido,
        "aberturas_trabalho_dia": _aberturas_trabalho_dia,
        "trabalho_hora": trabalho_hora,
        "cooldowns": cooldowns,
        "cobranca_disparada_dia": disparadas,
        "livro_preto_hoje": livro_preto_hoje,
        "pesadelo_sorteado": _pesadelo_sorteado,
        "pesadelo_dispara_min": _pesadelo_dispara_min,
        "pesadelos_dia": _pesadelos_dia,
        # K17: soneca feita/ativa + atencao do dia
        "soneca_tarde": {
            "feita": _soneca_feita_hoje,
            "ativa": _soneca_ativa,
            "ate_min": _soneca_ate_min,
            "desfecho": _soneca_desfecho,
            "birra_ate_min": _soneca_birra_ate_min,
            "atencao_dada": _atencao_dada_dia,
            "atencao_entorno": _atencao_entorno_dia,
            "atencao_divida": _atencao_divida_dia,
            "atencao_colo": _atencao_colo_dia},
        "objeto_filho_t": _objeto_filho_t,
        "onda2": _onda2.estado_save() if _onda2 else {},
        "gato_lixo_quebra": _gato_lixo_quebra.estado_save()
            if _gato_lixo_quebra else {},
        "ritual_noite": _ritual_noite.estado_save()
            if _ritual_noite else {},
        # Lista 7: banho/dentes dela + onde ficaram os props
        "banheiro_rotina": _banheiro.estado_save()
            if _banheiro else {},
        # K19: armario/historico/livro fora/influencia
        "livros_armario": _livros.estado_save()
            if _livros else {},
        # K20: relacao filho x gato
        "filho_gato": _filho.filho_gato_serializar()
            if _filho and _filho.has_method(
                "filho_gato_serializar") else {},
        # K40: ciclo do favor (JSON simples, sem no/rota)
        "favor_vizinha": favor_vizinha.serializar(),
        # K8: so disparos; calendario deriva do dia
        "semana_rotina": semana_rotina.para_save(),
        # K38: semanas concluidas/escalada/avisos/historico
        "domingo_conclusao": domingo_conclusao.para_save(),
        # T3.1: faixa/historico da escalada (chave opcional
        # v1; gate dev nao salva, faixa 4 nao restaura sem
        # aprovacao do Final 1)
        "escalada_estresse": escalada_estresse.para_save(),
        # T3.2/T3.3: idem, chaves opcionais v1
        "escalada_financeira":
            escalada_financeira.para_save(),
        "escalada_trabalho":
            escalada_trabalho.para_save(),
        # T3.4: chave opcional v1 (T3.5 e derivado)
        "casa_termometro": casa_termometro.para_save(),
        # T3.9: estoque/cooldowns (chave opcional v1;
        # T3.8 e derivado da sujeira, sem save)
        "alivios_estresse":
            alivios_estresse.para_save(),
        # T6: final 3 persiste (semana encenada + modulo);
        # pracinha do dia, desenho 100% e renda garantida
        # idem -- chaves opcionais, save antigo migra 0
        "final3": {
            "semana_encenada": _final3_semana_encenada,
            "domingo": final3_domingo.para_save()},
        "pracinha_cena_dia": _pracinha_cena_dia,
        "desenho_100_dia": _desenho_100_dia,
        "renda_garantida_dia": _renda_garantida_dia,
        "estresse_acordar_dia": _estresse_acordar_dia,
        # T1.2: tetos/cooldowns do motor + tempo ativo da
        # campanha; efeito ativo/aprovacoes nunca salvam
        "inconsistencia": {
            "motor": motor_inconsistencia.para_save(),
            "tempo_ativo_campanha_s":
                _tempo_ativo_campanha_s},
        # K16: aceita salva; aberta salva como aceita
        "trabalho_urgente": {
            "estado": "aceita" if _urgente_estado == "aberta"
                else _urgente_estado,
            "dia_disparo": _urgente_dia,
            "modulo": _urgente.estado()
                if _urgente_estado == "aberta" and _urgente
                else _urgente_modulo_estado}}


func aplicar_estado_save(dados: Dictionary) -> void:
    # N05: manha guiada nao persiste -- carregar (CONTINUAR
    # ou load no dia 1) encerra a sequencia, nunca reinicia
    _manha_guiada_etapa = -1
    _soltar_colo(false)
    _canal.clear()
    _telefone.clear()
    _escolha.clear()
    ativo = true
    dia = int(dados.get("dia", 1))
    hora_min = clampf(float(dados.get("hora_min", 330.0)),
        330.0, HORA_TETO_DIA)
    estado = String(dados.get("estado", "dia"))
    if estado not in ["abertura", "dia", "leitura"]:
        estado = "dia"
    mae = (dados.get("mae", {}) as Dictionary).duplicate()
    filho_nec = (dados.get("filho_nec", {})
        as Dictionary).duplicate()
    gato_nec = (dados.get("gato_nec", {})
        as Dictionary).duplicate()
    saldo = int(dados.get("saldo", SALDO_INICIAL))
    expectativas = (dados.get("expectativas", [])
        as Array).duplicate(true)
    cobrancas_amanha = (dados.get("cobrancas_amanha", [])
        as Array).duplicate(true)
    feito_dia = (dados.get("feito_dia", []) as Array).duplicate()
    momento_bom = String(dados.get("momento_bom", ""))
    tarefas_dia = int(dados.get("tarefas_dia", 0))
    descanso_real = float(dados.get("descanso_real", 0.0))
    _leitura_atual = String(dados.get("leitura_atual", ""))
    _desabou = bool(dados.get("desabou", false))
    _energia_amanha_delta = float(dados.get(
        "energia_amanha_delta", 0.0))
    _cobranca_saldo_ativa = bool(dados.get(
        "cobranca_saldo_ativa", false))
    _estresse_critico_min = float(dados.get(
        "estresse_critico_min", 0.0))
    _cafe_dia = int(dados.get("cafe_dia", 0))
    _cafe_segura_ate_min = float(dados.get(
        "cafe_segura_ate_min", -1.0))
    _cafe_ultimo_min = float(dados.get("cafe_ultimo_min", -1.0))
    _bocejos_dia = int(dados.get("bocejos_dia", 0))
    _proximo_bocejo_min = float(dados.get(
        "proximo_bocejo_min", 0.0))
    _porta_trancada = bool(dados.get("porta_trancada", false))
    _luzes_acesas_ao_fechar = int(dados.get(
        "luzes_acesas_ao_fechar", 0))
    _ritual_ultimo = (dados.get("ritual_ultimo", {})
        as Dictionary).duplicate(true)
    # K32: save com conta restaura; save antigo sem a chave
    # migra justo -- dia < 4 segue a grade normal, dia >= 4
    # o boleto chega hoje e vence em 3 dias (nunca nasce
    # atrasado por migracao, luz comeca zerada)
    var conta_salva: Dictionary = dados.get("conta_casa", {})
    if conta_salva.is_empty():
        _reiniciar_conta()
        if dia >= CONTA_PRIMEIRA_CHEGADA:
            _conta_chegada_dia = dia
            _conta_vencimento_dia = dia \
                + CONTA_ANTECEDENCIA_DIAS
    else:
        _conta_chegada_dia = maxi(1, int(
            conta_salva.get("chegada_dia",
                CONTA_PRIMEIRA_CHEGADA)))
        _conta_vencimento_dia = maxi(_conta_chegada_dia,
            int(conta_salva.get("vencimento_dia",
                CONTA_PRIMEIRO_VENCIMENTO)))
        _conta_luz_acumulada = clampi(int(
            conta_salva.get("luz_acumulada", 0)),
            0, CONTA_LUZ_TETO)
        _conta_ultima_paga_dia = int(
            conta_salva.get("ultima_paga_dia", -1))
        _conta_ultima_paga_total = int(
            conta_salva.get("ultima_paga_total", 0))
        _conta_aviso_chegada_venc = int(
            conta_salva.get("aviso_chegada_venc", -1))
        _conta_aviso_vencimento_venc = int(
            conta_salva.get("aviso_vencimento_venc", -1))
        _conta_aviso_atraso_dia = int(
            conta_salva.get("aviso_atraso_dia", -1))
        _conta_aviso_manha = ""
    _garantir_expectativa_conta()
    _devolucoes_dia = int(dados.get("devolucoes_dia", 0))
    _chuveiro_alivio = float(dados.get("chuveiro_alivio", 0.0))
    _banho_descanso_dia = float(dados.get(
        "banho_descanso_dia", 0.0))
    _gato_bancada_vezes = int(dados.get(
        "gato_bancada_vezes", 0))
    _filho_dorme_ate_min = float(dados.get(
        "filho_dorme_ate_min", 360.0))
    _evento_timer = float(dados.get("evento_timer", 90.0))
    _respiro_t = float(dados.get("respiro_t", 0.0))
    _cartoes_ui = (dados.get("cartoes", []) as Array) \
        .duplicate(true)
    _cartao_sel = int(dados.get("cartao_sel", -1))
    _bloco_interrompido = bool(dados.get(
        "bloco_interrompido", false))
    _aberturas_trabalho_dia = int(dados.get(
        "aberturas_trabalho_dia", 0))
    _trabalho_hora.clear()
    for hora in dados.get("trabalho_hora", {}):
        _trabalho_hora[int(hora)] = int(
            dados["trabalho_hora"][hora])
    _cooldowns.clear()
    for nome in dados.get("cooldowns", {}):
        _cooldowns[nome] = _tempo_real + float(
            dados["cooldowns"][nome])
    _cobranca_disparada_dia.clear()
    for id in dados.get("cobranca_disparada_dia", {}):
        _cobranca_disparada_dia[id] = int(
            dados["cobranca_disparada_dia"][id])
    livro_preto_hoje = bool(dados.get("livro_preto_hoje", false))
    _pesadelo_sorteado = bool(dados.get(
        "pesadelo_sorteado", false))
    _pesadelo_dispara_min = float(dados.get(
        "pesadelo_dispara_min", -1.0))
    _pesadelos_dia = int(dados.get("pesadelos_dia", 0))
    _pesadelo_ativo = false
    _pesadelo_relaxou_colo = false
    # K17: save antigo sem a chave migra zerado (soneca de
    # hoje ainda pode acontecer se a janela nao passou);
    # soneca ativa salva religa o visual, ou o sistema
    # resolve o desfecho no proximo _avancar se ja venceu
    var soneca_salva: Dictionary = dados.get(
        "soneca_tarde", {})
    _soneca_feita_hoje = bool(soneca_salva.get("feita", false))
    _soneca_ativa = bool(soneca_salva.get("ativa", false))
    _soneca_ate_min = float(soneca_salva.get("ate_min", -1.0))
    _soneca_desfecho = String(soneca_salva.get("desfecho", ""))
    _soneca_birra_ate_min = float(
        soneca_salva.get("birra_ate_min", -1.0))
    _atencao_dada_dia = float(
        soneca_salva.get("atencao_dada", 0.0))
    _atencao_entorno_dia = float(
        soneca_salva.get("atencao_entorno", 0.0))
    _atencao_divida_dia = float(
        soneca_salva.get("atencao_divida", 0.0))
    _atencao_colo_dia = float(
        soneca_salva.get("atencao_colo", 0.0))
    _soneca_sonolento_avisado = hora_min \
        >= SONECA_SONOLENTO_MIN
    if _soneca_ativa and hora_min < _soneca_ate_min:
        _ligar_visual_soneca()
    _objeto_filho_t = float(dados.get("objeto_filho_t", 0.0))
    if _onda2:
        # save antigo sem a chave: tempo dela recomeca zerado
        _onda2.aplicar_estado_save(
            dados.get("onda2", {}))
    if _gato_lixo_quebra:
        # save antigo sem a chave: lixo/quebra recomecam
        _gato_lixo_quebra.aplicar_estado_save(
            dados.get("gato_lixo_quebra", {}))
    if _ritual_noite:
        # save antigo sem a chave: ritual/cesta/album zeram
        _ritual_noite.aplicar_estado_save(
            dados.get("ritual_noite", {}))
    if _banheiro:
        # save antigo sem a chave migra neutro (Lista 7)
        _banheiro.aplicar_estado_save(
            dados.get("banheiro_rotina", {}))
    if _livros:
        # save antigo sem a chave: armario cheio e
        # historico reconstruido do K18 (migracao justa)
        _livros.aplicar_estado_save(
            dados.get("livros_armario", {}),
            _ritual_noite._historico_livros
            if _ritual_noite else [])
    # K20: save antigo sem a chave migra p/ neutro
    if _filho and _filho.has_method("filho_gato_restaurar"):
        _filho.filho_gato_restaurar(dados.get("filho_gato"))
    # K40: save antigo sem a chave migra p/ estado inicial
    # (VERSAO nao sobe); visita na porta nao salva, entao
    # a flag comeca desligada e o estado volta estavel
    favor_vizinha.restaurar(dados.get("favor_vizinha", null))
    _favor_visita_ativa = false
    # K8: save antigo sem a chave migra (dia salvo ja
    # diz o dia da semana; disparos recomecam)
    semana_rotina.aplicar_save(dados.get("semana_rotina"))
    # K38: save antigo sem a chave migra zerado (nenhuma
    # semana conclui retroativamente por migracao)
    domingo_conclusao.aplicar_save(
        dados.get("domingo_conclusao"))
    # T3.1: save antigo sem a chave migra neutro (faixa 0,
    # nenhuma escalada retroativa por migracao)
    escalada_estresse.aplicar_save(
        dados.get("escalada_estresse"))
    escalada_financeira.aplicar_save(
        dados.get("escalada_financeira"))
    escalada_trabalho.aplicar_save(
        dados.get("escalada_trabalho"))
    casa_termometro.aplicar_save(
        dados.get("casa_termometro"))
    alivios_estresse.aplicar_save(
        dados.get("alivios_estresse"))
    _estresse_acordar_dia = clampf(float(dados.get(
        "estresse_acordar_dia",
        float(mae.get("estresse", 10.0)))), 0.0, 60.0)
    # T1.2: save antigo sem a chave migra neutro (motor
    # zerado, tempo ativo 0); aplicar zera aprovacoes e
    # nenhum efeito ativo atravessa load
    var inconsistencia_salva: Dictionary = dados.get(
        "inconsistencia", {})
    motor_inconsistencia.aplicar_save(
        inconsistencia_salva.get("motor"))
    # aplicar_save zera aprovacoes: reaplicar a vigente
    # (so gato_encarando) ou o gato quebra apos load
    _reaplicar_aprovacoes_desconfortos()
    var final3_salvo: Dictionary = dados.get("final3", {})
    _final3_semana_encenada = maxi(int(
        final3_salvo.get("semana_encenada", 0)), 0)
    final3_domingo.aplicar_save(
        final3_salvo.get("domingo"))
    _pracinha_cena_dia = maxi(int(
        dados.get("pracinha_cena_dia", 0)), 0)
    _desenho_100_dia = maxi(int(
        dados.get("desenho_100_dia", 0)), 0)
    _renda_garantida_dia = maxi(int(
        dados.get("renda_garantida_dia", 0)), 0)
    _tempo_ativo_campanha_s = maxf(float(
        inconsistencia_salva.get(
            "tempo_ativo_campanha_s", 0.0)), 0.0)
    _inconsistencia_acum_s = 0.0
    _inconsistencia_ultimo_evento.clear()
    # K16: save antigo migra zerado; UI so abre no PC
    var urgente_salvo: Dictionary = dados.get(
        "trabalho_urgente", {})
    _urgente_estado = String(
        urgente_salvo.get("estado", ""))
    if _urgente_estado in ["ligando", "escolha", "aberta"]:
        _urgente_estado = "aceita" \
            if _urgente_estado == "aberta" else ""
    _urgente_dia = int(urgente_salvo.get("dia_disparo", 0))
    _urgente_modulo_estado = urgente_salvo.get(
        "modulo", {})
    _urgente_pausado_filho = false
    if _urgente:
        _urgente.fechar()
    if _objeto_no:
        _objeto_no.visible = _objeto_filho_t > 0.0
    _cafe_seq_vista = int(_main._cafe_concluido_seq)
    _trabalhando_antes = false
    _retomada_t = 0.0
    _ultimo_aviso_demanda = -1
    _expressao_mae_chave = ""
    _filho_expressao_chave = ""
    # divida: nos antigos saem, os salvos nascem uma vez so
    for d in dividas:
        if is_instance_valid(d["no"]):
            (d["no"] as Node3D).free()
    dividas.clear()
    _divida_seq = int(dados.get("divida_seq", 0))
    for salvo in dados.get("dividas", []):
        var pos_arr: Array = salvo.get("pos", [0, 0, 0])
        var cor_arr: Array = salvo.get("cor", [0.9, 0.6, 0.3])
        var tam_arr: Array = salvo.get("tamanho",
            [0.3, 0.12, 0.3])
        var criada := _criar_divida(
            String(salvo.get("tipo", "bagunca")),
            String(salvo.get("rotulo", "bagunça")),
            String(salvo.get("comodo", "sala")),
            Vector3(float(pos_arr[0]), float(pos_arr[1]),
                float(pos_arr[2])),
            Color(float(cor_arr[0]), float(cor_arr[1]),
                float(cor_arr[2])),
            Vector3(float(tam_arr[0]), float(tam_arr[1]),
                float(tam_arr[2])))
        if not criada.is_empty():
            criada["id"] = String(salvo.get("id",
                criada["id"]))
            (criada["no"] as Node3D).rotation.y = float(
                salvo.get("yaw", 0.0))
    _divida_raiz.visible = true
    _gato_extras.visible = true
    if _trabalho_painel:
        _trabalho_painel.visible = false
        _reconstruir_botoes_trabalho()
    # bordas do poll nao rendem de novo ao carregar
    _prev["vaso"] = _main._casa != null \
        and _main._casa.usando_vaso()
    _prev["torneira"] = _main._casa != null and _main._casa \
        .esta_ligado("banheiro_torneira")
    _prev["preparando"] = _main._preparando
    if estado == "leitura":
        _leitura_texto.text = _leitura_atual
        _leitura_painel.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        _leitura_painel.visible = false
    _atualizar_sol()
    _atualizar_celular(true)
    _atualizar_prompt_logica()



# ---------- check isolado Agente A (--teste-terror-a) ----------
## Ponta a ponta headless: pracinha campanha nova +
## CONTINUAR, gato pos-load, alivios, renda, utensilios,
## desenho %, pragas, Final 3/2/1 com arvore pausada.
## Nao e a suite --validar; imprime numeros reais.
func _teste_terror_a() -> void:
    for i in 3:
        await get_tree().process_frame
    var checks := {}
    var numeros := {}
    iniciar_campanha()
    for i in 2:
        await get_tree().process_frame
    checks["pracinha_viva_campanha_nova"] = \
        is_instance_valid(_cutscene_pracinha) \
        and not _cutscene_pracinha.is_queued_for_deletion()
    checks["desconfortos_aprovados"] = \
        motor_inconsistencia.aprovados_ids() \
        == motor_inconsistencia.APROVADOS_CAMPANHA
    # utensilios reais registrados + desgaste sobe
    var ids_ut: Array = \
        _utensilios_destruicao.ids_registrados()
    numeros["utensilios"] = ids_ut.size()
    _utensilios_destruicao.atualizar(120.0, {
        "estresse": 100.0, "sujeira": 1.0,
        "faixa_escalada": 3})
    numeros["desgaste_panela"] = snappedf(
        _utensilios_destruicao.desgaste(
            "panela_guardada"), 0.001)
    checks["utensilios_fiados"] = ids_ut.size() >= 5 \
        and numeros["desgaste_panela"] > 0.0
    # alivios registram (agua/escrever/receita) + sinais
    mae["estresse"] = 80.0
    mae["sede"] = 20.0
    var r_agua: Dictionary = alivios_estresse.registrar(
        "agua", {"estresse": 80.0, "sede": 20.0})
    var r_esc: Dictionary = alivios_estresse.registrar(
        "escrever", {"estresse": 80.0})
    var r_rec: Dictionary = alivios_estresse.registrar(
        "receita", {"estresse": 80.0,
            "receita_id": "omelete", "com_calma": true})
    numeros["alivios"] = [r_agua.get("alivio"),
        r_esc.get("alivio"), r_rec.get("alivio")]
    checks["alivios_registram"] = bool(r_agua["ok"]) \
        and bool(r_esc["ok"]) and bool(r_rec["ok"]) \
        and bool(alivios_estresse.sinais_dia().get(
            "alivio_imediato", false)) \
        and bool(alivios_estresse.sinais_dia().get(
            "pausa_verdade", false))
    # chocolate finito: estoque 1 -> registra -> 0 -> recusa
    alivios_estresse.estoque_chocolate = 1
    var r_choc: Dictionary = alivios_estresse.registrar(
        "chocolate", {"estresse": 80.0})
    var r_choc2: Dictionary = alivios_estresse.registrar(
        "chocolate", {"estresse": 80.0})
    checks["chocolate_finito"] = bool(r_choc["ok"]) \
        and alivios_estresse.estoque_chocolate == 0 \
        and not bool(r_choc2["ok"])
    # desenho por %: marcos + caps + sinal 100
    var tv = _main._fase_a.tv_danca_desenho()
    checks["desenho_pct"] = tv != null \
        and tv.marco_estresse_tema(7) == 100.0 \
        and tv.marco_estresse_tema(1) == 25.0 \
        and tv.cap_novos_dia(30.0) == 2 \
        and tv.cap_novos_dia(95.0) == 4
    if tv:
        var tv_checks: Dictionary = tv.testar()
        numeros["tv_checks"] = tv_checks
        checks["desenho_pct_testar"] = bool(
            tv_checks.get("desenho_pct_marcos", false)) \
            and bool(tv_checks.get(
                "desenho_pct_caps", false))
        numeros["danca_belly_no_glb"] = \
            tv._mae_tem_anim(&"danca_belly")
        numeros["danca_silly_no_glb"] = \
            tv._mae_tem_anim(&"danca_silly")
        # caminho real (mae.glb com as dancas do agente B):
        # iniciar_danca + _avancar_danca tem que disparar
        # danca_belly na 1a janela de gesto e danca_silly
        # na seguinte -- nao basta o fallback feliz/confiante
        estado = "dia"
        _jogador.global_position = Vector3(2.3, 0.05, -2.2)
        _filho.global_position = Vector3(2.3, 0.05, -1.4)
        var danca_comecou: bool = tv.iniciar_danca()
        tv._avancar_danca(0.1)
        numeros["danca_anim_1a_janela"] = \
            String(_jogador.animacao_atual())
        tv._avancar_danca(3.6)
        numeros["danca_anim_2a_janela"] = \
            String(_jogador.animacao_atual())
        if tv.dancando():
            tv.parar_danca(false)
        checks["danca_belly_silly_reais"] = \
            bool(numeros["danca_belly_no_glb"]) \
            and bool(numeros["danca_silly_no_glb"]) \
            and danca_comecou \
            and numeros["danca_anim_1a_janela"] \
                == "danca_belly" \
            and numeros["danca_anim_2a_janela"] \
                == "danca_silly"
        _ao_desenho_final_100(dia)
        checks["desenho_100_alimenta_dia"] = \
            _desenho_100_dia == dia
    # pragas: mosca bem menor que barata
    numeros["mosca_cm"] = _pragas.MOSCA_CORPO_CM
    checks["mosca_menor_barata"] = \
        _pragas.MOSCA_CORPO_CM < 4.5 \
        and _pragas.MOSCA_CORPO_CM >= 0.6 \
        and _pragas.MOSCA_CORPO_CM <= 1.0
    # pragas assentadas: barata/rato no y da superficie
    for i in 6:
        _pragas.atualizar(5.0, {"estresse": 100.0,
            "sujeira_por_comodo": {"cozinha": 6,
                "banheiro": 4, "sala": 4,
                "corredor": 4},
            "nivel_lixo": 100.0, "pratos_pia": 5,
            "comida_esquecida": true,
            "tempo_ativo_s": 99999.0,
            "pos_jogador": Vector3(5, 0, -3)})
    var assentadas := true
    var contagem_pragas := {}
    for item in _pragas._distribuicao:
        var tipo_p := String(item["tipo"])
        contagem_pragas[tipo_p] = int(
            contagem_pragas.get(tipo_p, 0)) + 1
        if tipo_p in ["barata", "rato"]:
            var tr: Transform3D = \
                _pragas._transform_individuo(item)
            var ancora_y := float(
                item["ancora"]["pos"].y)
            if absf(tr.origin.y - ancora_y) > 0.001:
                assentadas = false
    numeros["pragas_contagem"] = contagem_pragas
    checks["pragas_assentadas"] = assentadas \
        and contagem_pragas.size() >= 2
    # pracinha sabado campanha nova: trava + balao
    dia = 6
    hora_min = 900.0
    estado = "dia"
    feito_dia.clear()
    _pracinha_cena_dia = 0
    _jogador.global_position = Vector3(-4.8, 0.05, 4.0)
    _filho.global_position = Vector3(-4.2, 0.05, 4.0)
    _cutscene_pracinha.definir_manual(true)
    _poll_semana()
    checks["pracinha_dispara_trava"] = \
        _cutscene_pracinha.rodando() \
        and _cutscene_travada == "pracinha" \
        and _jogador.congelado_modal
    _cutscene_pracinha.atualizar(1.0)
    checks["pracinha_fala_balao"] = _main._fase_a \
        .fala_visivel()
    numeros["pracinha_fala"] = _main._fase_a.fala_texto()
    var hora_antes := hora_min
    for i in 40:
        _cutscene_pracinha.atualizar(1.0)
    checks["pracinha_termina_destrava"] = \
        not _cutscene_pracinha.rodando() \
        and _cutscene_travada == "" \
        and hora_min == hora_antes
    # CONTINUAR: save/load mantem pracinha + gato + final3
    _final3_semana_encenada = 3
    var salvo := estado_save()
    aplicar_estado_save(salvo)
    checks["continuar_gato_final3"] = \
        motor_inconsistencia.aprovados_ids() \
        == motor_inconsistencia.APROVADOS_CAMPANHA \
        and _final3_semana_encenada == 3 \
        and is_instance_valid(_cutscene_pracinha)
    dia = 13
    hora_min = 900.0
    estado = "dia"
    feito_dia.clear()
    _jogador.global_position = Vector3(-4.8, 0.05, 4.0)
    _filho.global_position = Vector3(-4.2, 0.05, 4.0)
    _poll_semana()
    checks["pracinha_continuar_dispara"] = \
        _cutscene_pracinha.rodando()
    # skip: mesmo estado final do fim natural + destrava
    _cutscene_pracinha.atualizar(2.0)
    var pulou: bool = _cutscene_pracinha.pular()
    var ef_prac: Dictionary = \
        _cutscene_pracinha.estado_final()
    checks["pracinha_skip_mesmo_estado"] = pulou \
        and bool(ef_prac.get("pronto", false)) \
        and bool(ef_prac.get("mae_em_casa", false)) \
        and bool(ef_prac.get("filho_em_casa", false)) \
        and bool(ef_prac.get("rotina_retomavel", false)) \
        and _cutscene_travada == ""
    _cutscene_pracinha.definir_manual(false)
    # renda garantida: consumidor gera bloco + teto
    _renda_garantida_dia = dia + 1
    dia += 1
    _gerar_expectativas()
    var tem_bloco := false
    for e in expectativas:
        if String(e.get("id", "")) == "bloco_manha":
            tem_bloco = true
    hora_min = 1200.0
    checks["renda_garantida_consumer"] = tem_bloco \
        and _teto_tarefas_hora() \
            == TETO_TAREFAS_HORA_EXPEDIENTE
    _renda_garantida_dia = 0
    # Final 3 domingo: mae no espelho, fala, semana segue
    dia = 7
    estado = "leitura"
    _final_pronto.clear()
    _final3_semana_encenada = 0
    _cutscene_final3.definir_manual(true)
    proximo_dia()
    checks["final3_dispara_trava"] = \
        _cutscene_final3.rodando() \
        and _cutscene_travada == "final3" \
        and _jogador.process_mode \
            == Node.PROCESS_MODE_ALWAYS \
        and _main.get("_pedidos") != null \
        and _main.get("_pedidos").process_mode \
            == Node.PROCESS_MODE_ALWAYS
    numeros["final3_mae_pos"] = str(
        _jogador.global_position)
    checks["final3_mae_no_espelho"] = absf(
        _jogador.global_position.x - 6.10) < 0.3 \
        and absf(_jogador.global_position.z
            - (-0.76)) < 0.3
    for i in 80:
        _cutscene_final3.atualizar(0.25)
        if bool(_cutscene_final3.estado().get(
                "legenda_visivel", false)):
            numeros["final3_fala"] = \
                _cutscene_final3.estado()[
                    "legenda_texto"]
    checks["final3_fala_exata"] = String(
        numeros.get("final3_fala", "")) \
        == "até amanhã filho"
    checks["final3_piscada"] = bool(
        _cutscene_final3.estado_final().get(
            "piscada_disparada", false)) or bool(
        _cutscene_final3.estado().get(
            "piscada_disparada", false))
    checks["final3_semana_segue"] = dia == 8 \
        and _cutscene_travada == "" \
        and _final3_semana_encenada == 1
    _cutscene_final3.definir_manual(false)
    # Final 2 ponta a ponta, arvore pausada (leitura);
    # terminou desconectado p/ nao trocar p/ menu no
    # meio do check (saida/menu sao da suite)
    if _cutscene_final2.terminou.is_connected(
            _ao_final2_terminou):
        _cutscene_final2.terminou.disconnect(
            _ao_final2_terminou)
    if _cutscene_final1.terminou.is_connected(
            _ao_final1_terminou):
        _cutscene_final1.terminou.disconnect(
            _ao_final1_terminou)
    estado = "leitura"
    _final_rodando = false
    _cutscene_final2.definir_manual(true)
    _policiais_final2.definir_manual(true)
    _final_pronto = {"final2_conta": true}
    get_tree().paused = true
    _disparar_final_pronto()
    checks["final2_dispara"] = \
        _cutscene_final2.rodando() \
        and _policiais_final2.nos().size() == 2 \
        and not _filho.visible
    numeros["final2_filho_pos"] = str(
        _filho.global_position)
    var negacao_texto := ""
    for i in 140:
        _policiais_final2.atualizar(0.25)
        _cutscene_final2.atualizar(0.25)
        var neg: Dictionary = _negacao_mae.estado()
        if String(neg.get("legenda_texto", "")) != "":
            negacao_texto = String(neg["legenda_texto"])
        if not _cutscene_final2.rodando():
            break
    var ef2: Dictionary = _cutscene_final2.estado_final()
    numeros["final2_estado"] = ef2
    numeros["negacao_texto"] = negacao_texto
    checks["final2_policiais2"] = bool(
        ef2.get("policiais_confirmados", false))
    checks["final2_negacao_exata"] = \
        negacao_texto == "não eu não fiz nada" \
        and bool(ef2.get("negacao_confirmada", false))
    checks["final2_virada_sem_pop"] = bool(
        ef2.get("virada_confirmada", false)) \
        and _filho.visible
    checks["final2_revelacao_prisao"] = bool(
        ef2.get("revelacao_confirmada", false)) \
        and bool(ef2.get("prisao_100_confirmada",
            false))
    checks["final2_jornal_manchete"] = String(
        ef2.get("manchete", "")) \
        == "MULHER É PRESA POR MATAR MARIDO E FILHO ENVENENADOS!" \
        and bool(ef2.get("manchete_definida", false)) \
        and not bool(ef2.get("jornal_placeholder", true)) \
        and bool(ef2.get("jornal_confirmado", false))
    numeros["policiais_estado"] = \
        _policiais_final2.estado()
    for i in 80:
        _policiais_final2.atualizar(0.25)
    numeros["policiais_depois"] = \
        _policiais_final2.estado()
    checks["final2_conducao"] = bool(
        ef2.get("conducao_confirmada", false))
    _destravar_cutscene()
    get_tree().paused = false
    # Final 1: gatilho ao vivo nos 100% (Lukas
    # 2026-12-30) -- domingo, primeira hora, faixa 0:
    # 99,9 nao dispara, 100 dispara na hora, sem
    # fechar o dia nem esperar escalada
    estado = "dia"
    dia = 7
    _tempo_ativo_campanha_s = 0.0
    escalada_estresse.limpar_campanha()
    _final_rodando = false
    _final_pronto.clear()
    _cutscene_final1.definir_manual(true)
    mae["estresse"] = 99.9
    var nao_disparou: bool = \
        not _checar_final1_estresse_100() \
        and not _cutscene_final1.rodando()
    mae["estresse"] = 100.0
    var disparou_100: bool = \
        _checar_final1_estresse_100()
    checks["final1_gatilho_100_ao_vivo"] = \
        nao_disparou and disparou_100 \
        and _cutscene_final1.rodando() \
        and _cutscene_travada == "final1"
    # queda nao congela com arvore pausada
    get_tree().paused = true
    checks["final1_dispara_always"] = \
        _cutscene_final1.rodando() \
        and _jogador.process_mode \
            == Node.PROCESS_MODE_ALWAYS \
        and _filho.process_mode \
            == Node.PROCESS_MODE_ALWAYS
    # prova real: AnimationPlayer da mae avanca com a
    # arvore pausada (frames de verdade, sem manual)
    var anim_antes := float(
        _jogador.get("_acao_tempo"))
    for i in 30:
        await get_tree().process_frame
    var anim_depois := float(
        _jogador.get("_acao_tempo"))
    numeros["queda_anim_tempo_restante"] = [
        anim_antes, anim_depois,
        String(_jogador.animacao_atual())]
    checks["final1_queda_avanca_pausado"] = \
        anim_antes > 0.0 \
        and anim_depois < anim_antes - 0.05
    for i in 100:
        _cutscene_final1.atualizar(0.25)
        if not _cutscene_final1.rodando():
            break
    var ef1: Dictionary = _cutscene_final1.estado_final()
    numeros["final1_estado"] = ef1
    checks["final1_conclui"] = bool(
        ef1.get("pronto", false))
    _destravar_cutscene()
    get_tree().paused = false
    var total := 0
    var passaram := 0
    for nome in checks:
        total += 1
        if bool(checks[nome]):
            passaram += 1
        print("TESTE_TERROR_A ", nome, " ",
            "OK" if bool(checks[nome]) else "FALHOU")
    print("TESTE_TERROR_A_NUMEROS ", numeros)
    print("TESTE_TERROR_A_RESULTADO ", passaram, "/",
        total)
    get_tree().quit(0 if passaram == total else 1)


# ---------- fotos (vistas fase_d_* no main) ----------

func preparar_foto(vista: String) -> void:
    _main._montar_layout_video()
    dia = 1
    saldo = SALDO_INICIAL - DESPESAS_MES
    _reiniciar_conta()
    _comecar_dia(false)
    # Ajuste 1: sem titulo/legenda/caixa de ajuda p/ esconder.
    match vista:
        "fase_d_celular":
            hora_min = 430.0
            mae["energia"] = 58.0
            mae["estresse"] = 42.0
            _jogador.definir_visao(true, true)
            _jogador.ir_para(Vector3(1.6, 0.05, -2.6),
                Vector3(4.2, 0.9, -3.4))
            _filho.ir_para_ponto(Vector2(3.1, 2.7),
                Vector2(1.6, 2.6))
            _main._fase_a.definir_celular_visivel(true)
        "fase_d_filho":
            hora_min = 490.0
            filho_nec["atencao"] = 78.0
            _jogador.definir_visao(true, true)
            _jogador.ir_para(Vector3(1.7, 0.05, -2.7),
                Vector3(3.2, 0.8, -2.8))
            _filho.ir_para_ponto(Vector2(2.9, 2.8),
                Vector2(1.7, 2.7))
            _filho.set_expressao(&"manhoso")
            _main._fase_a.mostrar_fala(_filho,
                "mãe…", 30.0, 1.45)
        "fase_d_trabalho":
            hora_min = 560.0
            _jogador.definir_visao(false, true)
            _jogador.ir_para(Vector3(8.65, 0.05, -1.9),
                Vector3(8.65, 0.9, -0.4))
            if not _main._casa.esta_ligado("escritorio_pc"):
                _main._casa.alternar("escritorio_pc", true)
            _main._casa.trabalhar()
            _poll_trabalho(0.0)
            _selecionar_cartao(0)
        "fase_d_leitura":
            hora_min = 1290.0
            _cafe_dia = 1
            _cafe_ultimo_min = 960.0
            _porta_trancada = false
            # foto legivel: pendencias curtas, ritual a mostra
            _limpar_dividas_teste()
            expectativas.clear()
            cobrancas_amanha.clear()
            feito_dia = ["tomou café", "filho comeu",
                "rodada de demandas concluída"]
            momento_bom = "o filho riu no colo"
            tarefas_dia = 9
            _jogador.definir_visao(true, true)
            _jogador.ir_para(Vector3(1.6, 0.05, -2.6),
                Vector3(4.2, 0.9, -3.4))
            _fechar_dia(false)
            # foto: sem o congelamento modal o frame desenha
            get_tree().paused = false
        "onda2_pesadelo":
            # K29: noite, ele acordou chamando ao lado da cama
            hora_min = 1230.0  # 20:30
            _main._alternar_porta("quarto_principal")
            var cama: Dictionary = _main._pecas["cama_casal"]
            var centro: Vector3 = (cama["no"] as Node3D) \
                .global_position
            _filho.forcar_dormindo(centro, float(cama["yaw"]))
            forcar_pesadelo()
            # encena ja levantado ao lado da cama, encarando
            # a mae (foto nao espera a transicao de levantar)
            var lado: Vector3 = _filho._lado_cama()
            _filho.ir_para_ponto(Vector2(lado.x, -lado.z),
                Vector2(lado.x - 0.95, -lado.z - 0.95))
            _filho._pesadelo = true
            _filho._dormir_fase = "pesadelo"
            _filho.estado = "pesadelo"
            _filho.get_node("Expressao") \
                .definir_piscar_ativo(false)
            _filho.set_expressao(&"chorando")
            _filho.congelar_acao(&"conversa", 1.0)
            _filho.definir_ativo(false)  # vigia nao teleporta
            if _main._cobertor_filho:
                _main._cobertor_filho.visible = true
            # 1a pessoa dela entrando no quarto: ele e a cama
            # leem de frente, balao do chamado por cima
            _jogador.definir_visao(false, true)
            _jogador.ir_para(
                _filho.global_position + Vector3(-1.30, 0.05, 1.30),
                _filho.global_position + Vector3(0.25, 0.72, 0))
            _jogador.set_expressao(&"preocupada")
            _main._fase_a.call_deferred(
                "definir_celular_visivel", false)
            _jogador.get_node("Expressao") \
                .definir_piscar_ativo(false)
            _main._fase_a.mostrar_fala(_filho,
                "mãe… tive um sonho ruim",
                30.0, 1.38)
    _atualizar_celular(true)
    _atualizar_prompt_logica()


## --teste-manha-guiada (N05/N06, isolado): sequencia do
## dia 1 por evento real, fora de ordem sem repreensao,
## dia 2/load nao repetem, conta inicial no celular.
## Salva screenshot do 1o pensamento em user://screenshots.
func _teste_manha_guiada() -> void:
    for i in 3:
        await get_tree().process_frame
    var checks := {}
    iniciar_campanha()
    await get_tree().process_frame
    checks["primeiro_pensamento_vida"] = \
        _manha_guiada_etapa == 0 \
        and _main._prompt.text \
            == "05:30… levanta, mainha."
    _atualizar_celular(true)
    var conta_no_celular := false
    var pilha: Array = [_main._hud_nova]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is Label and (no as Label).text.contains(
                "Contas do pacote inicial pagas: -500"):
            conta_no_celular = true
        pilha.append_array(no.get_children())
    checks["conta_inicial_no_celular"] = conta_no_celular \
        and saldo == SALDO_INICIAL - DESPESAS_MES
    # prova visual do 1o pensamento (xvfb; headless pula)
    await RenderingServer.frame_post_draw
    var img := get_viewport().get_texture().get_image()
    if img and not img.is_empty():
        DirAccess.make_dir_recursive_absolute(
            ProjectSettings.globalize_path(
                "user://screenshots"))
        var caminho := ProjectSettings.globalize_path(
            "user://screenshots/"
            + "screenshot_manha_guiada.png")
        print("APTO_SCREENSHOT ", caminho, " erro=",
            img.save_png(caminho),
            " tamanho=", img.get_size())
    # levantou -> pensamento do celular com o botao dele
    _main._deitada_em = ""
    estado = "dia"
    _poll_manha_guiada(0.1)
    checks["levantou_pede_celular"] = \
        _manha_guiada_etapa == 1 \
        and _main._prompt.text.begins_with(
            "Deixa eu ver o celular rapidinho.")
    # abriu e fechou o celular -> pensamento do cafe
    _main._fase_a.definir_celular_visivel(true)
    _poll_manha_guiada(0.1)
    _main._fase_a.definir_celular_visivel(false)
    _poll_manha_guiada(0.1)
    checks["viu_celular_pede_cafe"] = \
        _manha_guiada_etapa == 2 \
        and _main._prompt.text \
            == "Primeiro o café dele. " \
                + "Depois eu penso em mim."
    # cafe cumprido -> aguarda trabalho em silencio
    feito_dia.append("filho comeu")
    _poll_manha_guiada(0.1)
    checks["cafe_cumprido_aguarda_trabalho"] = \
        _manha_guiada_etapa == 3
    # sentou/trabalhou -> pensamento do trabalho e fim
    _main._casa._trabalhando = true
    _poll_manha_guiada(0.1)
    checks["trabalhou_pensamento_e_fim"] = \
        _manha_guiada_etapa == -1 \
        and _main._prompt.text \
            == "Agora o trabalho. Se ele chamar, eu paro."
    _main._casa._trabalhando = false
    # fora de ordem: campanha nova, levanta e trabalha
    # antes do cafe -> pula direto, sem repreender
    iniciar_campanha()
    _main._deitada_em = ""
    estado = "dia"
    _main._casa._trabalhando = true
    _poll_manha_guiada(0.1)
    checks["fora_de_ordem_trabalho_pula"] = \
        _manha_guiada_etapa == -1 \
        and _main._prompt.text \
            == "Agora o trabalho. Se ele chamar, eu paro."
    _main._casa._trabalhando = false
    # tempo como rede: celular nunca aberto -> cafe em 45 s
    iniciar_campanha()
    _main._deitada_em = ""
    estado = "dia"
    _poll_manha_guiada(0.1)
    _poll_manha_guiada(46.0)
    checks["tempo_sem_celular_avanca"] = \
        _manha_guiada_etapa == 2
    # dia 2 nao repete; load no dia 1 nao reinicia
    dia = 2
    _poll_manha_guiada(0.1)
    checks["dia2_nao_repete"] = _manha_guiada_etapa == -1
    iniciar_campanha()
    aplicar_estado_save({"dia": 1, "hora_min": 400.0,
        "estado": "dia", "mae": mae.duplicate(),
        "filho_nec": filho_nec.duplicate(),
        "gato_nec": gato_nec.duplicate(),
        "saldo": saldo})
    checks["load_nao_reinicia"] = _manha_guiada_etapa == -1
    var passaram := 0
    for nome in checks:
        if bool(checks[nome]):
            passaram += 1
        print("TESTE_MANHA_GUIADA ", nome, " ",
            "OK" if bool(checks[nome]) else "FALHOU")
    print("TESTE_MANHA_GUIADA_RESULTADO ", passaram, "/",
        checks.size(), " ",
        "OK" if passaram == checks.size() else "FALHOU")
    get_tree().quit(
        0 if passaram == checks.size() else 1)


# ---------- checks da Fase D (input real onde da) ----------

func testar_fase_d() -> void:
    _main._montar_layout_video()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    if _main._sentado_em != "":
        _main._levantar(true)
    _jogador.parar_animacao()
    _jogador.set_exaustao(0.0)
    # D1: abertura na cama, relogio 45 min, filho acorda 06:00
    iniciar_campanha()
    await get_tree().create_timer(0.2).timeout
    var d1: bool = ativo and estado == "abertura" \
        and _main._deitada_em == "cama_casal" \
        and _filho.esta_dormindo() \
        and hora_texto() == "05:30" \
        and absf(duracao_dia_seg() - 2700.0) < 1.0 \
        and saldo == SALDO_INICIAL - DESPESAS_MES
    avancar_minutos_jogo(35.0)  # 06:05
    await get_tree().create_timer(0.1).timeout
    d1 = d1 and not _filho.esta_dormindo()
    # levanta com E de verdade
    await _main._apertar_tecla(KEY_E)
    var t := 0.0
    while _main._deitada_em != "" and t < 6.0:
        await get_tree().create_timer(0.2).timeout
        t += 0.2
    d1 = d1 and _main._deitada_em == "" and estado == "dia"
    # F8 dev avanca 1 hora; celular vivo acompanha
    var antes_f8 := hora_min
    await _main._apertar_tecla(KEY_F8)
    d1 = d1 and hora_min >= antes_f8 + 59.0 \
        and _main._fase_a.celular_relogio_texto() == hora_texto()
    print("TESTE_FASE_D_D1_RELOGIO abertura_filho_45min_f8=",
        d1, " hora=", hora_texto(), " ",
        "OK" if d1 else "FALHOU")
    # D2: decaimento Biblia + resolver (agua T, cafe, vaso)
    _jogador.ir_para(Vector3(1.75, 0.05, -4.80),
        Vector3(1.75, 0.8, -5.55))
    mae["sede"] = 30.0
    mae["energia"] = 70.0
    gato_nec["agua"] = 100.0
    gato_nec["caixa"] = 0.0
    avancar_minutos_jogo(60.0)
    var d2: bool = mae["energia"] < 65.0 and mae["sede"] < 25.0
    # Ajuste 5: beber agua pede copo limpo e vazio na mao
    _main._rotina.item("copo_mae")["estado"] = "limpo"
    _main._rotina.item("copo_mae")["cafe"] = ""
    _main._rotina.pegar("copo_mae")
    await _main._apertar_tecla(KEY_T)  # beber agua no copo
    await get_tree().create_timer(3.6).timeout
    d2 = d2 and mae["sede"] > 55.0 \
        and _main._rotina.estado_item("copo_mae") == "limpo"
    _main._rotina.devolver()
    mae["energia"] = 30.0
    mae["estresse"] = 90.0
    _atualizar_corpo(0.016)
    d2 = d2 and _jogador.fator_logica < 1.0 \
        and _jogador.sensibilidade_mouse < _sensibilidade_base \
        and absf((_jogador.camera as Camera3D).h_offset) >= 0.0
    forcar_derramar_cafe = true
    var dividas_antes := dividas.size()
    _terminar_cafe()
    d2 = d2 and dividas.size() == dividas_antes + 1
    mae["banheiro"] = 90.0
    _prev["vaso"] = false
    # simula o vaso pelo estado real da casa
    _main._casa._usando_vaso = true
    _poll_interacoes(0.016)
    _main._casa._usando_vaso = false
    d2 = d2 and mae["banheiro"] <= 10.0
    print("TESTE_FASE_D_D2_CORPO decaimento_agua_tremor_cafe=",
        d2, " sede=", int(mae["sede"]), " banheiro=",
        int(mae["banheiro"]), " fator=", _jogador.fator_logica,
        " ", "OK" if d2 else "FALHOU")
    # D3: demanda 3 degraus, colo com T, chamar Y, objeto B
    _filho.ir_para_ponto(Vector2(2.60, 2.80), Vector2(1.75, 2.80))
    _jogador.ir_para(Vector3(2.05, 0.05, -2.80),
        Vector3(2.60, 0.8, -2.80))
    for k in filho_nec:
        filho_nec[k] = 10.0
    filho_nec["atencao"] = 50.0
    var d3: bool = degrau_demanda_filho() == 1
    filho_nec["atencao"] = 70.0
    d3 = d3 and degrau_demanda_filho() == 2
    filho_nec["atencao"] = 92.0
    _atualizar_expressao_filho()
    d3 = d3 and degrau_demanda_filho() == 3 \
        and _filho.expressao_atual() == &"chorando"
    mae["estresse"] = 20.0
    await _main._apertar_tecla(KEY_T)  # colo
    await get_tree().create_timer(0.3).timeout
    d3 = d3 and _colo and _main._item_na_mao() != "" \
        and _colo_limite == 60.0 \
        and filho_nec["atencao"] > 85.0  # sem ganho na pegada
    await get_tree().create_timer(2.2).timeout
    d3 = d3 and filho_nec["atencao"] < 88.0  # rende no colo
    await _main._apertar_tecla(KEY_T)  # solta
    await get_tree().create_timer(0.2).timeout
    d3 = d3 and not _colo
    _filho.definir_ativo(false)
    await _main._apertar_tecla(KEY_B)  # dar objeto
    d3 = d3 and _objeto_filho_t > 0.0
    await _main._apertar_tecla(KEY_Y)  # chamar
    d3 = d3 and filho_nec["atencao"] < 70.0
    print("TESTE_FASE_D_D3_FILHO degraus_colo_objeto_chamar=",
        d3, " atencao=", int(filho_nec["atencao"]),
        " objeto=", snappedf(_objeto_filho_t, 0.1), " ",
        "OK" if d3 else "FALHOU")
    # D4: divida por comodo, lavar pratos, organizacao
    _main._rotina.item("prato_mae")["estado"] = "sujo"
    _main._rotina.item("prato_mae")["local"] = "pia"
    var d4: bool = _pratos_sujos_na_pia() >= 1 \
        and divida_por_comodo().has("cozinha") \
        and organizacao() < 100.0
    _jogador.ir_para(Vector3(1.75, 0.05, -4.80),
        Vector3(1.75, 0.8, -5.55))
    _canal.clear()
    await _main._apertar_tecla(KEY_T)  # lavar (ou divida perto)
    if not _canal.is_empty() \
            and _canal["tipo"] == "divida":
        _concluir_canal(_canal.duplicate())
        _canal.clear()
        await _main._apertar_tecla(KEY_T)
    await get_tree().create_timer(8.6).timeout
    d4 = d4 and _main._rotina.estado_item("prato_mae") == "limpo" \
        and _main._rotina.local_item("prato_mae") == "bancada"
    print("TESTE_FASE_D_D4_DIVIDA comodos_lavar_organizacao=",
        d4, " org=", int(organizacao()), " ",
        "OK" if d4 else "FALHOU")
    # D5: ate 3 visiveis, cumprir devolve, prazo cobra
    var d5: bool = expectativas_visiveis().size() <= 3 \
        and expectativas_visiveis().size() >= 1
    for e in expectativas:
        if e["id"] == "cafe_filho":
            e["estado"] = "pendente"
    hora_min = 430.0
    _registrar_feito("filho comeu")
    _checar_expectativas()
    var cafe_cumprida := false
    for e in expectativas:
        if e["id"] == "cafe_filho":
            cafe_cumprida = e["estado"] == "cumprida"
    d5 = d5 and cafe_cumprida
    print("TESTE_FASE_D_D5_EXPECTATIVAS visiveis_cumprir=",
        d5, " ", "OK" if d5 else "FALHOU")
    # D6: trabalho cartoes, pagamento, interrupcao/retomada,
    # ressalva trabalho em pe + G/mover encerra
    _jogador.ir_para(Vector3(8.65, 0.05, -1.90),
        Vector3(8.65, 0.9, -0.40))
    if not _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.alternar("escritorio_pc", true)
    var saldo_antes := saldo
    var d6: bool = _main._casa.trabalhar()
    await get_tree().create_timer(0.4).timeout
    d6 = d6 and _trabalhando() and _trabalho_painel.visible
    _retomada_t = 0.0
    _selecionar_cartao(0)
    var grupo_certo := int(CORES_TRABALHO[
        int(_cartoes_ui[0]["cor"])][2])
    d6 = d6 and _agrupar(grupo_certo) \
        and saldo == saldo_antes + PAGAMENTO_TAREFA
    # levanta (interrompe) e retoma cobrando retomada
    _main._levantar()
    t = 0.0
    while _trabalhando() and t < 5.0:
        await get_tree().create_timer(0.2).timeout
        t += 0.2
    d6 = d6 and not _trabalhando() and _bloco_interrompido
    _main._casa.trabalhar()
    await get_tree().create_timer(0.4).timeout
    d6 = d6 and _trabalhando() and _retomada_t > 0.0
    _retomada_t = 0.0
    # em pe: sem a cadeira do escritorio, trabalhar() fica
    # em pe; gesto G tem que encerrar (ressalva)
    _main._levantar(true)
    await get_tree().create_timer(0.3).timeout
    if _trabalhando():
        _main._casa.encerrar_trabalho()
    _main._devolver("cadeira_escritorio")
    _retomada_t = 0.0
    _main._casa.trabalhar()
    await get_tree().create_timer(0.3).timeout
    _retomada_t = 0.0
    var em_pe: bool = _trabalhando() \
        and _main._sentado_em == ""
    if em_pe:
        await _main._apertar_tecla(KEY_G)
        await get_tree().create_timer(0.4).timeout
        _poll_trabalho(0.016)
    d6 = d6 and em_pe and not _trabalhando()
    if _trabalhando():
        _main._casa.encerrar_trabalho()
    print("TESTE_FASE_D_D6_TRABALHO cartoes_pagamento_retomada=",
        d6, " saldo=", saldo, " em_pe=", em_pe, " ",
        "OK" if d6 else "FALHOU")
    # guardas de API sobre estado incompativel (ressalva)
    _main._deitada_em = "cama_casal"
    var guardas: bool = not _main._sentar("sofa") \
        and not _main._casa.trabalhar()
    _main._deitada_em = ""
    _jogador.parar_animacao()
    print("TESTE_FASE_D_GUARDAS_API sentar_trabalhar_deitada=",
        guardas, " ", "OK" if guardas else "FALHOU")
    # D7: eventos, telefone com escolha, cumprimento, respiro
    var d7: bool = disparar_evento("gato_derruba")
    d7 = d7 and disparar_evento("telefone") \
        and not _telefone.is_empty()
    await _main._apertar_tecla(KEY_T)  # atende
    await get_tree().create_timer(0.3).timeout
    d7 = d7 and _telefone.is_empty()
    if not _escolha.is_empty():
        await _main._apertar_tecla(KEY_Y)  # adia cobranca
    hora_min = 800.0
    d7 = d7 and cumprimento_hora() == "Boa tarde"
    disparar_evento("sobrecarga")
    d7 = d7 and _respiro_t > 0.0
    _respiro_t = 0.0
    if _main._visita and _main._visita.ativo():
        _main._visita.cancelar()
    print("TESTE_FASE_D_D7_EVENTOS telefone_gato_respiro=",
        d7, " ", "OK" if d7 else "FALHOU")
    # D8: leitura, divida atravessa, 3 dias sem soft-lock
    # P0.1: a leitura do dia 1 tem que mandar dormir e
    # comecar o dia 2 (cabecalho e rodape conferidos, nao
    # so o contador depois do Enter -- foi o rodape "dia 24"
    # que o Lukas viu, com save antigo dia 23 ressuscitado)
    var dividas_antes_d8 := dividas.size()
    hora_min = 1200.0
    _fechar_dia(false)
    var d8_etapas := {}
    d8_etapas["dia1"] = dia == 1
    d8_etapas["leitura"] = estado == "leitura"
    # cabecalho atual traz o dia da semana (N15, emocao
    # antes dos numeros): "Dia 1 (segunda) — como foi o
    # dia dela"
    d8_etapas["cabecalho"] = leitura_texto().begins_with(
        "Dia 1 (") and leitura_texto().contains(
        ") — como foi o dia dela")
    d8_etapas["rodape_dia2"] = leitura_texto().contains(
        "dormir e começar o dia 2")
    d8_etapas["saldo"] = leitura_texto().contains("Saldo")
    var d8: bool = d8_etapas.values().all(
        func(v): return bool(v))
    await _main._apertar_tecla(KEY_ENTER)
    await get_tree().create_timer(0.3).timeout
    d8_etapas["enter_dia2"] = dia == 2
    d8_etapas["enter_abertura"] = estado == "abertura"
    d8_etapas["divida_atravessa"] = \
        dividas.size() >= dividas_antes_d8
    d8 = d8 and d8_etapas["enter_dia2"] \
        and d8_etapas["enter_abertura"] \
        and d8_etapas["divida_atravessa"]
    for esperado in [3, 4]:
        _fechar_dia(false)
        proximo_dia()
        await get_tree().create_timer(0.2).timeout
        d8_etapas["dia%d" % esperado] = dia == esperado \
            and ativo
        d8 = d8 and d8_etapas["dia%d" % esperado]
    if not d8:
        print("D8_DEBUG etapas=", d8_etapas, " dia=", dia,
            " estado=", estado, " ativo=", ativo,
            " dividas=", dividas.size(), "/",
            dividas_antes_d8, " leitura_inicio=",
            leitura_texto().substr(0, 120))
    print("TESTE_FASE_D_D8_DIAS leitura_divida_3dias=", d8,
        " dia=", dia, " triangulos=", medidas()["triangulos"],
        " ", "OK" if d8 else "FALHOU")
    await _testar_correcao_d()
    await _testar_fechamento_d()
    await _testar_onda1_cafe_ritual()
    _testar_k32_conta_celular()
    await _testar_onda2_nao_incentivo_pesadelo()
    await _testar_onda2_chuva_lista_tempo()
    await _testar_onda3_gato_lixo_quebra()
    await _testar_onda3_ritual_foto_roupa()
    await _testar_colo_andar()
    _testar_k17_soneca_atencao()
    _testar_k19_livros_armario()
    # restaura o mundo p/ o resto da suite
    desativar()
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _jogador.parar_animacao()
    _jogador.set_exaustao(0.0)
    _jogador.ir_para(Vector3(2.30, 0.05, -2.85),
        Vector3(4.30, 0.9, -2.85))
    _filho.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80), Vector2(2.30, 2.85))
    _gato.definir_ativo(false)
    if _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.sair_pc()
    _main._montar_layout_video()



## ---------- checks da correcao da Fase D ----------
## Input real (T/Y/B/E/Enter/F8/teclas do trabalho/WASD via
## action_press) onde da; API so p/ encenar estado.
func _limpar_dividas_teste() -> void:
    for d in dividas:
        if is_instance_valid(d["no"]):
            (d["no"] as Node3D).queue_free()
    dividas.clear()


func _grupo_certo_cartao(i: int) -> int:
    return int(CORES_TRABALHO[int(_cartoes_ui[i]["cor"])][2])



## Diagnostico do D_SPAM: registra SO o primeiro elo que
## quebra (com foto do estado), sem afrouxar assercao
## nenhuma -- a cadeia c4 era um AND mudo e a falha
## intermitente nao dizia onde tinha caido.
func _c4_marca(ok: bool, falhas: Array, nome: String) -> Array:
    if not ok and falhas.is_empty():
        falhas.append("%s atencao=%.1f energia=%.1f sede=%.1f higiene=%.1f beleza=%.1f canal=%s lixo=%.0f quebra=%s sentado=%s item=%s filho_dormindo=%s filho_sentado=%s preparando=%s telefone=%s jogador=%s acao=%s" % [
            nome, float(filho_nec.get("atencao", -1.0)),
            float(mae.get("energia", -1.0)),
            float(mae.get("sede", -1.0)),
            float(mae.get("higiene", -1.0)),
            float(mae.get("beleza", -1.0)),
            String(_canal.get("tipo", "")),
            _gato_lixo_quebra.nivel_lixo()
                if _gato_lixo_quebra else -1.0,
            _gato_lixo_quebra.quebra_atual()
                if _gato_lixo_quebra else "?",
            String(_main._sentado_em), _main._item_na_mao(),
            _filho.esta_dormindo(), String(_filho.sentado_em),
            _main._preparando, not _telefone.is_empty(),
            _jogador.global_position,
            String(_acao_contextual().get("tipo", ""))])
    return falhas


func _testar_correcao_d() -> void:
    _limpar_dividas_teste()
    # 1) ficar na cama: 18:30 nao fecha (cochilo/noite
    # existe), >=21:00 fecha, hora nunca passa do teto
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    avancar_minutos_jogo(780.0)  # 05:30 -> 18:30 deitada
    var c1: bool = estado == "abertura" \
        and _main._deitada_em == "cama_casal" \
        and hora_texto() == "18:30"
    avancar_minutos_jogo(180.0)  # -> 21:30
    c1 = c1 and estado == "leitura" and hora_min <= 1410.0
    avancar_minutos_jogo(600.0)  # leitura: nao anda
    c1 = c1 and hora_min <= 1410.0
    print("TESTE_CORRECAO_D_CAMA_FECHA cochilo_1830_teto=",
        c1, " hora=", hora_texto(), " ",
        "OK" if c1 else "FALHOU")
    await _main._apertar_tecla(KEY_ENTER)
    await get_tree().create_timer(0.3).timeout
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    # 2) pausa/leitura modais: WASD/F8/E nao agem, relogio
    # congela, Enter espera pausa/inventario fecharem
    var c2: bool = dia == 2 and estado == "abertura"
    await _main._apertar_tecla(KEY_E)  # levanta
    var t := 0.0
    while _main._deitada_em != "" and t < 6.0:
        await get_tree().create_timer(0.2).timeout
        t += 0.2
    var pos_antes: Vector3 = _jogador.global_position
    var hora_antes := hora_min
    _filho.definir_ativo(true)
    _filho.iniciar_ronda(1)
    var filho_antes: Vector3 = _filho.global_position
    _main._alternar_pausa()
    Input.action_press("mover_frente")
    await get_tree().create_timer(0.6).timeout
    Input.action_release("mover_frente")
    await _main._apertar_tecla(KEY_F8)
    c2 = c2 and get_tree().paused \
        and _jogador.global_position.distance_to(
            pos_antes) < 0.01 \
        and _filho.global_position.distance_to(
            filho_antes) < 0.01 \
        and absf(hora_min - hora_antes) < 0.01
    _main._alternar_pausa()
    _filho.definir_ativo(false)
    c2 = c2 and not get_tree().paused
    _fechar_dia(false)
    pos_antes = _jogador.global_position
    Input.action_press("mover_frente")
    await get_tree().create_timer(0.5).timeout
    Input.action_release("mover_frente")
    await _main._apertar_tecla(KEY_E)
    c2 = c2 and estado == "leitura" \
        and _jogador.global_position.distance_to(
            pos_antes) < 0.01
    _main._alternar_pausa()
    await _main._apertar_tecla(KEY_ENTER)
    c2 = c2 and estado == "leitura" and dia == 2
    _main._alternar_pausa()
    _main._inventario.visible = true
    await _main._apertar_tecla(KEY_ENTER)
    c2 = c2 and estado == "leitura" and dia == 2
    _main._inventario.visible = false
    await _main._apertar_tecla(KEY_ENTER)
    await get_tree().create_timer(0.3).timeout
    c2 = c2 and dia == 3 and not get_tree().paused
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    print("TESTE_CORRECAO_D_MODAL pausa_leitura_wasd_enter=",
        c2, " dia=", dia, " ", "OK" if c2 else "FALHOU")
    # 3) cobranca dia1->3: dedupe, dono no celular, resolver
    # limpa, pagar limpa, saldo negativo cobra uma vez
    _limpar_dividas_teste()
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    estado = "dia"
    hora_min = 730.0
    _checar_expectativas()  # cafe + bloco da manha perdidos
    _registrar_cobranca("exp_bloco_manha", "duplicada",
        "trabalho", "bloco_manha")
    var ids_cobranca := {}
    for c in cobrancas_amanha:
        ids_cobranca[String(c["id"])] = \
            int(ids_cobranca.get(String(c["id"]), 0)) + 1
    var c3: bool = int(ids_cobranca.get(
        "exp_bloco_manha", 0)) == 1
    _fechar_dia(false)
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    var exp_cobranca := {}
    for e in expectativas:
        if e["id"] == "cobranca_exp_bloco_manha":
            exp_cobranca = e
    _atualizar_celular(true)
    c3 = c3 and not exp_cobranca.is_empty() \
        and exp_cobranca["dono"] == "trabalho" \
        and not String(exp_cobranca["texto"]).contains(
            "Resolver: Resolver:") \
        and _main._hud_nova.tarefas_texto().contains(
            "Trabalho")  # dono visivel (secao do celular)
    c3 = c3 and mae["energia"] < 70.0  # tempo pra mim
    # perdido ontem = energia menor hoje
    tarefas_dia = 6
    _checar_expectativas()
    c3 = c3 and exp_cobranca["estado"] == "cumprida"
    saldo = 200
    _telefone = {"tipo": "cobranca", "restante": 14.0}
    _main._deitada_em = ""
    estado = "dia"
    _atender_telefone()
    c3 = c3 and not _escolha.is_empty()
    await _main._apertar_tecla(KEY_T)  # paga 50
    c3 = c3 and saldo == 150 and _escolha.is_empty()
    saldo = -10
    _fechar_dia(false)
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    var n_saldo := 0
    for e in expectativas:
        if e["id"] == "cobranca_saldo_negativo" \
                and e["estado"] == "pendente":
            n_saldo += 1
    _fechar_dia(false)
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    var n_saldo2 := 0
    for e in expectativas:
        if e["id"] == "cobranca_saldo_negativo" \
                and e["estado"] == "pendente":
            n_saldo2 += 1
    c3 = c3 and n_saldo == 1 and n_saldo2 == 1
    saldo = 100
    _checar_expectativas()
    var saldo_resolvido := false
    for e in expectativas:
        if e["id"] == "cobranca_saldo_negativo":
            saldo_resolvido = e["estado"] == "cumprida"
    c3 = c3 and saldo_resolvido
    print("TESTE_CORRECAO_D_COBRANCA dia1_3_resolvendo=",
        c3, " saldo=", saldo, " ",
        "OK" if c3 else "FALHOU")
    # 4) anti-spam colo/B/Y/cafe/lavar + canal + guardas +
    # filho sentado/sono + soltar sem teleporte
    _limpar_dividas_teste()
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    estado = "dia"
    hora_min = 600.0
    _filho.ir_para_ponto(Vector2(2.60, 2.80),
        Vector2(2.05, 2.80))
    _jogador.ir_para(Vector3(2.05, 0.05, -2.80),
        Vector3(2.60, 0.8, -2.80))
    for k in filho_nec:
        filho_nec[k] = 10.0
    filho_nec["atencao"] = 80.0
    var falhas_c4: Array = []
    var c4: bool = _pegar_colo() \
        and filho_nec["atencao"] > 75.0
    falhas_c4 = _c4_marca(c4, falhas_c4, "colo_pegar")
    await get_tree().create_timer(2.2).timeout
    c4 = c4 and filho_nec["atencao"] < 78.0
    falhas_c4 = _c4_marca(c4, falhas_c4, "colo_atencao_cai")
    _soltar_colo()
    _filho.definir_ativo(false)
    c4 = c4 and not _pegar_colo()  # cooldown do colo
    falhas_c4 = _c4_marca(c4, falhas_c4, "colo_cooldown")
    _dar_objeto()
    var objeto_t1 := _objeto_filho_t
    _dar_objeto()
    c4 = c4 and objeto_t1 > 0.0 \
        and _objeto_filho_t <= objeto_t1
    falhas_c4 = _c4_marca(c4, falhas_c4, "objeto_b_spam")
    _objeto_filho_t = 0.0
    if _objeto_no:
        _objeto_no.visible = false
    _chamar_filho()
    var atencao_y := float(filho_nec["atencao"])
    _chamar_filho()
    c4 = c4 and absf(float(filho_nec["atencao"])
        - atencao_y) < 0.01
    falhas_c4 = _c4_marca(c4, falhas_c4, "chamar_y_spam")
    _filho.definir_ativo(false)
    mae["energia"] = 50.0
    _main._preparando = true
    await get_tree().create_timer(0.2).timeout
    _main._preparando = false  # cancelado: nao paga
    await get_tree().create_timer(0.3).timeout
    c4 = c4 and mae["energia"] < 52.0
    falhas_c4 = _c4_marca(c4, falhas_c4, "cafe_cancelado_nao_paga")
    _main._cafe_concluido_seq += 1  # conclusao natural
    await get_tree().create_timer(0.3).timeout
    c4 = c4 and mae["energia"] > 54.0
    falhas_c4 = _c4_marca(c4, falhas_c4, "cafe_concluido_paga")
    _main._rotina.item("prato_mae")["estado"] = "sujo"
    _main._rotina.item("prato_mae")["local"] = "pia"
    # prato do armario limpo na pia TAMBEM lava (2026-12-27)
    _main._rotina.item("prato_filho")["estado"] = "limpo"
    _main._rotina.item("prato_filho")["local"] = "pia"
    var sujos_antes := _pratos_sujos_na_pia()
    var lavados := _lavar_pratos()
    c4 = c4 and sujos_antes >= 2 and lavados >= 2 \
        and _pratos_sujos_na_pia() == sujos_antes - lavados \
        and _lavar_pratos() == 0
    falhas_c4 = _c4_marca(c4, falhas_c4, "lavar_pia")
    _jogador.ir_para(Vector3(1.75, 0.05, -4.80),
        Vector3(1.75, 0.8, -5.55))
    mae["sede"] = 30.0
    gato_nec["agua"] = 100.0
    gato_nec["caixa"] = 0.0
    _canal.clear()
    # Ajuste 5: beber agua pede copo limpo e vazio na mao
    _main._rotina.item("copo_mae")["estado"] = "limpo"
    _main._rotina.item("copo_mae")["cafe"] = ""
    _main._rotina.pegar("copo_mae")
    await _main._apertar_tecla(KEY_T)  # beber agua (canal)
    var canal_tipo := String(_canal.get("tipo", ""))
    var canal_restante := float(_canal.get("restante", 0.0))
    await _main._apertar_tecla(KEY_T)  # nao reinicia/troca
    c4 = c4 and canal_tipo == "beber_agua" \
        and String(_canal.get("tipo", "")) == "beber_agua" \
        and float(_canal.get("restante", 99.0)) \
            <= canal_restante
    falhas_c4 = _c4_marca(c4, falhas_c4, "beber_canal_nao_reinicia")
    await get_tree().create_timer(3.6).timeout
    c4 = c4 and mae["sede"] > 55.0 \
        and _main._rotina.carregando() == "copo_mae" \
        and _main._rotina.estado_item("copo_mae") == "limpo"
    falhas_c4 = _c4_marca(c4, falhas_c4, "beber_sede_sobe")
    # regressao (flaky D_SPAM): cafe derramado vira divida na
    # bancada a 1,47 m da pia; quem esta NA pia bebendo nao
    # pode ter o T sequestrado pela divida (era o sorteio do
    # derramou que fazia o teste cair ~1 em 6 rodadas)
    _criar_divida("derramado", "café derramado na bancada",
        "cozinha", Vector3(3.22, 0.93, -4.90),
        Color(0.30, 0.18, 0.10), Vector3(0.45, 0.02, 0.35))
    c4 = c4 and String(_acao_contextual().get("tipo", "")) \
        == "beber_agua"
    falhas_c4 = _c4_marca(c4, falhas_c4,
        "beber_divida_bancada_nao_sequestra")
    for d in dividas.duplicate():
        if String(d["tipo"]) == "derramado":
            (d["no"] as Node3D).queue_free()
            dividas.erase(d)
    _main._rotina.devolver()  # maos livres p/ o colo abaixo
    _telefone = {"tipo": "cobranca", "restante": 14.0}
    _main._deitada_em = "cama_casal"
    c4 = c4 and String(_acao_contextual().get("tipo", "")) \
        == "telefone_bloqueado"
    falhas_c4 = _c4_marca(c4, falhas_c4, "telefone_deitada_guarda")
    await _main._apertar_tecla(KEY_T)
    c4 = c4 and not _telefone.is_empty()
    falhas_c4 = _c4_marca(c4, falhas_c4, "telefone_deitada_nao_atende")
    _telefone.clear()
    _main._deitada_em = ""
    _filho.ir_para_ponto(Vector2(2.60, 2.80),
        Vector2(2.05, 2.80))
    _jogador.ir_para(Vector3(2.05, 0.05, -2.80),
        Vector3(2.60, 0.8, -2.80))
    for k in filho_nec:
        filho_nec[k] = 10.0
    filho_nec["atencao"] = 92.0
    _filho.sentado_em = "sofa"
    c4 = c4 and String(_acao_contextual().get("tipo", "")) \
        == "atender_filho"
    falhas_c4 = _c4_marca(c4, falhas_c4, "filho_sentado_contextual")
    _filho.sentado_em = ""
    filho_nec["atencao"] = 10.0
    filho_nec["sono"] = 92.0
    c4 = c4 and String(_acao_contextual().get("tipo", "")) \
        == "dormir_filho"
    falhas_c4 = _c4_marca(c4, falhas_c4, "filho_sono_contextual")
    filho_nec["sono"] = 10.0
    _cooldowns.erase("colo")
    _jogador.ir_para(Vector3(7.00, 0.05, -4.50),
        Vector3(7.00, 0.9, -5.50))
    _filho.global_position = Vector3(6.60, 0.02, -4.50)
    c4 = c4 and _pegar_colo()
    falhas_c4 = _c4_marca(c4, falhas_c4, "colo_quarto")
    _soltar_colo()
    var pos_solto: Vector3 = _filho.global_position
    await get_tree().create_timer(0.5).timeout
    c4 = c4 and pos_solto.x > 5.25 \
        and _filho.esperando_mae() \
        and _filho.global_position.distance_to(
            pos_solto) < 0.01
    falhas_c4 = _c4_marca(c4, falhas_c4, "soltar_sem_teleporte")
    _filho.sair_da_espera()
    _filho.definir_ativo(false)
    # torneira/roupa: borda repetida nao rende
    _jogador.ir_para(Vector3(6.10, 0.05, -1.15),
        Vector3(6.10, 0.8, -0.75))
    mae["higiene"] = 50.0
    _main._casa._interativos["banheiro_torneira"]["ligado"] \
        = true
    _prev["torneira"] = false
    _poll_interacoes(0.016)
    var higiene_torneira := float(mae["higiene"])
    _prev["torneira"] = false
    _poll_interacoes(0.016)
    c4 = c4 and higiene_torneira > 55.0 \
        and absf(float(mae["higiene"])
            - higiene_torneira) < 0.01
    falhas_c4 = _c4_marca(c4, falhas_c4, "torneira_borda")
    _main._casa._interativos["banheiro_torneira"]["ligado"] \
        = false
    mae["beleza"] = 50.0
    _ao_casa_alternado("guarda_roupa_roupas", true)
    var beleza_roupa := float(mae["beleza"])
    _ao_casa_alternado("guarda_roupa_roupas", true)
    c4 = c4 and beleza_roupa == 65.0 \
        and float(mae["beleza"]) == 65.0
    falhas_c4 = _c4_marca(c4, falhas_c4, "roupa_borda")
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    print("TESTE_CORRECAO_D_SPAM colo_b_y_cafe_lavar_guardas=",
        c4, " falhas=", falhas_c4, " ",
        "OK" if c4 else "FALHOU")
    # 5) trabalho: clique/teclas 1-9, teto/hora, hora extra,
    # retomada sempre, cartoes resetam, cadeira ocupada
    _limpar_dividas_teste()
    _main._montar_layout_video()
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    estado = "dia"
    hora_min = 560.0  # expediente da manha
    _jogador.ir_para(Vector3(8.65, 0.05, -1.90),
        Vector3(8.65, 0.9, -0.40))
    if not _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.alternar("escritorio_pc", true)
    var saldo_t0 := saldo
    var c5: bool = _main._casa.trabalhar()
    await get_tree().create_timer(0.4).timeout
    c5 = c5 and _trabalhando() and _retomada_t == 0.0
    descanso_real = 0.0
    _avancar(1.0, 10.0)  # trabalhando: nao e tempo pra mim
    c5 = c5 and descanso_real == 0.0
    var grade := _trabalho_painel.get_node(
        "Caixa/Grade") as GridContainer
    var caixa_trab := _trabalho_painel.get_node(
        "Caixa") as VBoxContainer
    var indice_clique := 0
    (grade.get_child(indice_clique) as Button) \
        .pressed.emit()
    (caixa_trab.get_child(2 + _grupo_certo_cartao(
        indice_clique)) as Button).pressed.emit()
    c5 = c5 and saldo == saldo_t0 + 20
    var indice_tecla := -1
    for i in _cartoes_ui.size():
        if not _cartoes_ui[i]["feito"]:
            indice_tecla = i
            break
    await _main._apertar_tecla((KEY_1 + indice_tecla) as Key)
    await _main._apertar_tecla(
        (KEY_7 + _grupo_certo_cartao(indice_tecla)) as Key)
    c5 = c5 and saldo == saldo_t0 + 40 and tarefas_dia == 2
    var indice3 := -1
    for i in _cartoes_ui.size():
        if not _cartoes_ui[i]["feito"]:
            indice3 = i
            break
    await _main._apertar_tecla((KEY_1 + indice3) as Key)
    await _main._apertar_tecla(
        (KEY_7 + _grupo_certo_cartao(indice3)) as Key)
    c5 = c5 and saldo == saldo_t0 + 40 \
        and not _cartoes_ui[indice3]["feito"]  # teto da hora
    hora_min = 730.0  # almoco: hora extra teto 1 + estresse
    mae["estresse"] = 30.0
    await _main._apertar_tecla(
        (KEY_7 + _grupo_certo_cartao(indice3)) as Key)
    c5 = c5 and saldo == saldo_t0 + 60 \
        and mae["estresse"] > 30.0
    _main._levantar(true)
    await get_tree().create_timer(0.4).timeout
    c5 = c5 and not _trabalhando()
    c5 = c5 and _main._casa.trabalhar()
    await get_tree().create_timer(0.4).timeout
    c5 = c5 and _retomada_t > 0.0  # retomada sempre cobra
    _retomada_t = 0.0
    _fechar_dia(false)
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    c5 = c5 and tarefas_dia == 0 and _cartoes_ui.is_empty() \
        and not _trabalho_painel.visible
    _main._deitada_em = ""
    estado = "dia"
    _main._montar_layout_video()
    _jogador.ir_para(Vector3(8.65, 0.05, -1.90),
        Vector3(8.65, 0.9, -0.40))
    if not _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.alternar("escritorio_pc", true)
    _filho.sentado_em = "cadeira_escritorio"
    c5 = c5 and not _main._casa.trabalhar() \
        and not _trabalhando()
    _filho.sentado_em = ""
    print("TESTE_CORRECAO_D_TRABALHO teclas_teto_retomada=",
        c5, " saldo=", saldo, " ",
        "OK" if c5 else "FALHOU")
    # 6) desabar por estresse e deitar real >=21:00
    _limpar_dividas_teste()
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    estado = "dia"
    hora_min = 600.0
    mae["estresse"] = 95.0
    mae["energia"] = 60.0
    avancar_minutos_jogo(25.0)
    var c6: bool = estado == "leitura"
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    c6 = c6 and hora_texto() == "06:30" \
        and mae["energia"] <= 62.0
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    estado = "dia"
    hora_min = 1270.0
    _jogador.ir_para(Vector3(6.15, 0.05, -4.30),
        Vector3(7.30, 0.8, -4.80))
    _main._deitar()
    c6 = c6 and _main._deitada_em == "cama_casal"
    avancar_minutos_jogo(5.0)
    c6 = c6 and estado == "leitura"
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    print("TESTE_CORRECAO_D_DESABAR estresse_deitar_real=",
        c6, " ", "OK" if c6 else "FALHOU")
    # 7) balao da visita por hora + 8) eventos/divida/UI
    _main._deitada_em = ""
    estado = "dia"
    var c7 := true
    for dados in [[600.0, "Bom dia"], [800.0, "Boa tarde"],
            [1200.0, "Boa noite"]]:
        hora_min = float(dados[0])
        if _main._visita.ativo():
            _main._visita.cancelar()
        c7 = c7 and _main._visita.tocar_campainha(
            "carteiro_m")
        # integracao G7: corpo carrega em segundo plano;
        # espera spawnar (a fala real e na conversa, com NPC)
        var espera_spawn := 0.0
        while _main._visita.npc_no() == null \
                and espera_spawn < 5.0:
            await get_tree().create_timer(0.05).timeout
            espera_spawn += 0.05
        _fala_visita()
        c7 = c7 and String(_main._fase_a.fala_texto()) \
            .contains(String(dados[1]))
        _main._visita.cancelar()
    print("TESTE_CORRECAO_D_BALAO_HORA profissao=",
        c7, " ", "OK" if c7 else "FALHOU")
    _limpar_dividas_teste()
    _respiro_t = 60.0
    var c8: bool = not disparar_evento("telefone") \
        and not disparar_evento("visita") \
        and evento_bloqueado_manual()
    await _main._apertar_tecla(KEY_1)  # [dev] nao fura respiro
    await _main._apertar_tecla(KEY_2)
    c8 = c8 and not _main._visita.ativo() \
        and not _main._telefone_ativo
    _telefone = {"tipo": "entrega", "restante": 14.0}
    c8 = c8 and String(_acao_contextual()["rotulo"]) \
        .contains("número desconhecido")
    _escolha = {"tipo": "pagar_cobranca", "valor": 50,
        "rotulo": "T — pagar 50 · Y — adiar"}
    c8 = c8 and String(_acao_contextual()["tipo"]) \
        == "escolha"  # prompt T = acao T (escolha primeiro)
    _escolha.clear()
    _telefone.clear()
    # Ajuste 1: o guia mora so no painel H (hud_nova).
    var guia: String = _main._hud_nova.texto_ajuda()
    c8 = c8 and guia.contains("um botão só") \
        and guia.contains("F volta") \
        and guia.contains("roda de ações") \
        and guia.contains("C celular") \
        and guia.contains("[dev]") \
        and _main._ajuda == null
    _telefone = {"tipo": "entrega", "restante": 0.01}
    _poll_eventos(0.02)
    c8 = c8 and not _main._visita.ativo()
    var tem_entrega := false
    for c in cobrancas_amanha:
        if String(c["id"]) == "entrega":
            tem_entrega = true
    c8 = c8 and tem_entrega
    _respiro_t = 0.0
    _criar_divida("copo", "copo na cozinha", "sala",
        Vector3(2.00, 0.05, -5.00), Color.WHITE,
        Vector3(0.16, 0.10, 0.16))
    var n_div := dividas.size()
    _criar_divida("copo", "copo de novo", "sala",
        Vector3(2.20, 0.05, -5.00), Color.WHITE,
        Vector3(0.16, 0.10, 0.16))
    c8 = c8 and dividas.size() == n_div \
        and dividas[0]["comodo"] == "cozinha"
    for i in 20:
        _criar_divida("tipo_%d" % i, "bagunca %d" % i, "sala",
            Vector3(1.00 + i * 0.05, 0.05, -1.00),
            Color.WHITE, Vector3(0.2, 0.1, 0.2))
    c8 = c8 and dividas.size() <= MAX_DIVIDAS
    gato_nec["caixa"] = 90.0
    gato_nec["agua"] = 100.0
    _jogador.ir_para(Vector3(7.35, 0.05, -2.20),
        Vector3(7.35, 0.5, -2.75))
    c8 = c8 and String(_acao_contextual().get("tipo", "")) \
        == "caixa_gato"
    var tigela: Node3D = _main._fase_a.item(
        "tigela_gato")["no"]
    _jogador.ir_para(tigela.global_position
        + Vector3(0.0, 0.05, 0.60),
        tigela.global_position + Vector3(0.0, 0.4, 0.0))
    c8 = c8 and String(_acao_contextual().get("tipo", "")) \
        != "caixa_gato"
    _main._fase_a.definir_celular_visivel(false)
    var assinatura_antes := _celular_assinatura
    _atualizar_celular()
    c8 = c8 and _celular_assinatura == assinatura_antes
    _main._fase_a.definir_celular_visivel(true)
    c8 = c8 and _leitura_texto.get_parent() \
        is ScrollContainer
    _jogador.ir_para(Vector3(2.30, 0.05, -2.85),
        Vector3(4.30, 0.9, -2.85))
    _prompt_logica.text = "T — teste"
    _prompt_logica.visible = true
    _main._atualizar_comodo_atual()
    # Ajuste 1: entrar no comodo nao mostra titulo/legenda.
    c8 = c8 and _main._legenda == null \
        and _main._titulo == null
    _prompt_logica.visible = false
    _main._atualizar_comodo_atual()
    print("TESTE_CORRECAO_D_EVENTOS respiro_divida_ui=",
        c8, " dividas=", dividas.size(), " ",
        "OK" if c8 else "FALHOU")
    _limpar_dividas_teste()
    # 9) proximo_dia limpa estado preso de todo tipo
    iniciar_campanha()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    estado = "dia"
    _main._deitada_em = ""
    _main._sentar("sofa")
    _main._preparando = true
    _main._telefone_ativo = true
    _main._casa._usando_vaso = true
    _main._casa._fase_vaso = "sentada"
    _main._casa._trocando_roupa = true
    _main._inventario.visible = true
    _main._modo_inventario = true
    _jogador.inventario_aberto = true
    if not _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.alternar("escritorio_pc", true)
    _main._visita.tocar_campainha("visita_f1")
    _fechar_dia(false)
    var c9: bool = estado == "leitura"
    _main._inventario.visible = false
    proximo_dia()
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    c9 = c9 and estado == "abertura" \
        and _main._sentado_em == "" \
        and not _main._preparando \
        and not _main._telefone_ativo \
        and not _main._casa.usando_vaso() \
        and not _main._casa.trocando_roupa() \
        and not _main._inventario.visible \
        and not _main._modo_inventario \
        and not _jogador.inventario_aberto \
        and not _main._casa.menu_pc_aberto() \
        and not _trabalhando() \
        and not _main._visita.ativo() \
        and _main._carregando == "" \
        and _main._posicionando == "" \
        and _canal.is_empty() and _telefone.is_empty() \
        and _escolha.is_empty() and not _colo
    var visita_cobrada := false
    for e in expectativas:
        if e["id"] == "cobranca_visita_ignorada":
            visita_cobrada = true
    c9 = c9 and visita_cobrada
    print("TESTE_CORRECAO_D_LIMPEZA proximo_dia_estado=",
        c9, " ", "OK" if c9 else "FALHOU")
    _limpar_dividas_teste()


## ---------- checks do fechamento da Fase D ----------
## Cobranca impossivel (4 ids dia 1->3 + retorno direto),
## painel/menu na leitura, T/Y/B/F8 sem vazar, tween na
## pausa, anti-farm residual, limiares e visita/objeto.

func _exp_estado(id: String) -> String:
    for e in expectativas:
        if String(e["id"]) == id:
            return String(e["estado"])
    return ""


func _tem_cobranca_amanha(id: String) -> bool:
    for c in cobrancas_amanha:
        if String(c["id"]) == id:
            return true
    return false


## Espera por condicao com teto (teste): frame lento sob
## carga nao vira falha se o estado chega; teto estourado
## continua falhando de verdade.
func _esperar_teste(condicao: Callable,
        teto_s := 4.0) -> bool:
    var t := 0.0
    while t < teto_s:
        if condicao.call():
            return true
        await get_tree().create_timer(0.05).timeout
        t += 0.05
    return condicao.call()


func _preparar_dia_teste(hora: float) -> void:
    # determinismo do teste (flaky FECHAMENTO_D): o diretor
    # nao sorteia evento no meio dos awaits (telefone/visita
    # aleatorios bloqueavam a garantida) e respiro de teste
    # anterior nao vaza; quem testa respiro arma depois
    _evento_timer = 99999.0
    _respiro_t = 0.0
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _main._sentado_em = ""
    _main._preparando = false
    _main._telefone_ativo = false
    _jogador.parar_animacao()
    estado = "dia"
    hora_min = hora
    # estado forcado p/ "dia" sem sincronizar o modal
    # deixava a arvore pausada (leitura anterior) com
    # modal=false: gato/filho PAUSABLE congelados e
    # avancar_minutos_jogo recusando (K15/K29 na suite)
    _main._atualizar_congelamento_modal()


func _testar_fechamento_d() -> void:
    # 1) quatro ids dia 1->3: nascem ao fechar, ligacao/
    # visita garantida de manha, atender/pagar resolve,
    # somem e nao voltam; retorno direto no T tambem resolve
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(1200.0)
    var saldo_saudavel := saldo
    _telefone = {"tipo": "trabalho", "restante": 14.0}
    var f1: bool = _main._visita.tocar_campainha("visita_f1")
    _fechar_dia(false)
    f1 = f1 and _tem_cobranca_amanha("trabalho_telefone") \
        and _tem_cobranca_amanha("visita_ignorada")
    if not f1:
        print("FECHAMENTO_DEBUG passo=dia1_fecha tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    proximo_dia()
    _preparar_dia_teste(490.0)  # 08:10, saldo saudavel
    f1 = f1 and dia == 2 and saldo_saudavel > 400 \
        and _exp_estado("cobranca_trabalho_telefone") \
            == "pendente" \
        and _exp_estado("cobranca_visita_ignorada") \
            == "pendente"
    _poll_eventos(0.016)  # garantida: trabalho liga
    f1 = f1 and String(_telefone.get("tipo", "")) == "trabalho"
    if not f1:
        print("FECHAMENTO_DEBUG passo=garantida_trabalho tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    if not _telefone.is_empty():
        _telefone["restante"] = 999.0  # expiracao nao e o teste
    await _main._apertar_tecla(KEY_T)  # atende o trabalho
    f1 = f1 and _exp_estado("cobranca_trabalho_telefone") \
        == "cumprida"
    _main._telefone_ativo = false
    _jogador.parar_animacao()
    if not _main._visita.ativo():
        _poll_eventos(0.016)  # garantida: visita volta
    f1 = f1 and _main._visita.ativo()
    if not f1:
        print("FECHAMENTO_DEBUG passo=garantida_visita tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    _main._visita._timer = 9999.0  # paciencia nao e o teste
    _main._visita._estado = "conversa_dentro"
    _visita_estado_ant = "esperando"
    _poll_eventos(0.016)  # conversa = visita atendida
    f1 = f1 and _exp_estado("cobranca_visita_ignorada") \
        == "cumprida"
    _main._visita.cancelar()
    # dia 2 fecha com escolha (telefone) + entrega tocando
    _preparar_dia_teste(1200.0)
    _telefone = {"tipo": "entrega", "restante": 14.0}
    _escolha = {"tipo": "pagar_cobranca", "valor": 50,
        "rotulo": "T — pagar 50 · Y — adiar"}
    _fechar_dia(false)
    var prazos_ok := true
    for c in cobrancas_amanha:
        if String(c["id"]) in ["telefone", "entrega"]:
            prazos_ok = prazos_ok \
                and float(c["prazo"]) >= 1290.0
    f1 = f1 and _tem_cobranca_amanha("telefone") \
        and _tem_cobranca_amanha("entrega") and prazos_ok
    proximo_dia()
    _preparar_dia_teste(490.0)
    if not f1:
        print("FECHAMENTO_DEBUG passo=dia2_fecha tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    var saldo_dia3 := saldo
    f1 = f1 and dia == 3 and saldo > 400
    _poll_eventos(0.016)  # garantida mesmo com saldo bom
    f1 = f1 and String(_telefone.get("tipo", "")) == "cobranca"
    if not _telefone.is_empty():
        _telefone["restante"] = 999.0
    await _main._apertar_tecla(KEY_T)  # atende a cobranca
    f1 = f1 and not _escolha.is_empty()
    await _main._apertar_tecla(KEY_T)  # paga 50
    f1 = f1 and saldo == saldo_dia3 - 50 \
        and _exp_estado("cobranca_telefone") == "cumprida"
    _main._telefone_ativo = false
    _jogador.parar_animacao()
    if not f1:
        print("FECHAMENTO_DEBUG passo=pagou_cobranca tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    _poll_eventos(0.016)  # garantida: entrega liga
    f1 = f1 and String(_telefone.get("tipo", "")) == "entrega"
    if not _telefone.is_empty():
        _telefone["restante"] = 999.0
    await _main._apertar_tecla(KEY_T)  # atende a entrega
    f1 = f1 and _exp_estado("cobranca_entrega") == "cumprida"
    _main._telefone_ativo = false
    _jogador.parar_animacao()
    if not f1:
        print("FECHAMENTO_DEBUG passo=atendeu_entrega tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    if _main._visita.ativo():
        _main._visita.cancelar()
    _fechar_dia(false)
    proximo_dia()
    _preparar_dia_teste(490.0)
    for id in IDS_COBRANCA_RETORNO:
        f1 = f1 and not _tem_cobranca_amanha(id) \
            and _exp_estado("cobranca_" + id) != "pendente"
    # retorno direto no T (sem ligacao): os 4 ids de novo,
    # antes das 08:00 a garantida nem dispara e o T resolve
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(1200.0)
    _registrar_cobranca("telefone",
        "Pagar a cobrança do telefone (50)", "cobrança",
        "telefone", 50)
    _registrar_cobranca("entrega",
        "Receber a entrega que ficou pra amanhã", "entrega",
        "entrega")
    _registrar_cobranca("trabalho_telefone",
        "Retornar a ligação do trabalho", "trabalho",
        "trabalho_telefone")
    _registrar_cobranca("visita_ignorada",
        "Visita de ontem ficou na porta", "visita",
        "visita_ignorada")
    _fechar_dia(false)
    proximo_dia()
    _preparar_dia_teste(400.0)
    _poll_eventos(0.016)
    f1 = f1 and _telefone.is_empty() \
        and not _main._visita.ativo()
    var saldo_retorno := saldo
    for id in IDS_COBRANCA_RETORNO:
        f1 = f1 and String(_acao_contextual().get("tipo", "")) \
            == "retorno_cobranca"
        await _main._apertar_tecla(KEY_T)
        if not _canal.is_empty():
            _canal["restante"] = 0.01
            _poll_interacoes(0.02)
        f1 = f1 and _exp_estado("cobranca_" + id) == "cumprida"
    if not f1:
        print("FECHAMENTO_DEBUG passo=retorno_direto tel=",
            _telefone, " visita=",
            _main._visita.estado(), " escolha=",
            _escolha, " hora=", hora_min,
            " saldo=", saldo, " canal=", _canal,
            " exp_trab=", _exp_estado(
            "cobranca_trabalho_telefone"),
            " exp_vis=", _exp_estado(
            "cobranca_visita_ignorada"),
            " exp_tel=", _exp_estado(
            "cobranca_telefone"),
            " exp_ent=", _exp_estado(
            "cobranca_entrega"))
    f1 = f1 and saldo == saldo_retorno - 50
    _fechar_dia(false)
    proximo_dia()
    _preparar_dia_teste(490.0)
    for id in IDS_COBRANCA_RETORNO:
        f1 = f1 and not _tem_cobranca_amanha(id) \
            and _exp_estado("cobranca_" + id) != "pendente"
    print("TESTE_FECHAMENTO_D_COBRANCAS quatro_ids_dia1_3=",
        f1, " dia=", dia, " saldo=", saldo, " ",
        "OK" if f1 else "FALHOU")
    # 2) painel de trabalho/menu PC nao cobre a leitura;
    # T/Y/B/F8 nao vazam por inventario/menu PC; tween para
    _limpar_dividas_teste()
    _main._montar_layout_video()
    iniciar_campanha()
    _preparar_dia_teste(560.0)
    _jogador.ir_para(Vector3(8.65, 0.05, -1.90),
        Vector3(8.65, 0.9, -0.40))
    if not _main._casa.esta_ligado("escritorio_pc"):
        _main._casa.alternar("escritorio_pc", true)
    var f2: bool = _main._casa.trabalhar()
    f2 = f2 and await _esperar_teste(
        func() -> bool: return _trabalho_painel.visible)
    _fechar_dia(false)
    f2 = f2 and estado == "leitura" \
        and _leitura_painel.visible \
        and not _trabalho_painel.visible \
        and not _main._casa.menu_pc_aberto()
    proximo_dia()
    _preparar_dia_teste(560.0)
    _main._casa._abrir_menu_pc()
    f2 = f2 and _main._casa.menu_pc_aberto()
    _fechar_dia(false)
    f2 = f2 and _leitura_painel.visible \
        and not _main._casa.menu_pc_aberto() \
        and not _trabalho_painel.visible
    proximo_dia()
    _preparar_dia_teste(600.0)
    _escolha = {"tipo": "pagar_cobranca", "valor": 50,
        "rotulo": "T — pagar 50 · Y — adiar"}
    var saldo_f2 := saldo
    var hora_f2 := hora_min
    _main._inventario.visible = true
    for tecla in [KEY_T, KEY_Y, KEY_B, KEY_F8]:
        await _main._apertar_tecla(tecla)
    f2 = f2 and not _escolha.is_empty() and saldo == saldo_f2 \
        and absf(hora_min - hora_f2) < 5.0 \
        and _objeto_filho_t == 0.0 and _canal.is_empty()
    _main._inventario.visible = false
    _main._casa._abrir_menu_pc()
    for tecla in [KEY_T, KEY_Y, KEY_B, KEY_F8]:
        await _main._apertar_tecla(tecla)
    f2 = f2 and not _escolha.is_empty() and saldo == saldo_f2 \
        and absf(hora_min - hora_f2) < 5.0 \
        and _objeto_filho_t == 0.0 and _canal.is_empty()
    _main._casa.sair_pc()
    _escolha.clear()
    # tween da porta congela na pausa e retoma depois
    _jogador.ir_para(Vector3(2.30, 0.05, -2.85),
        Vector3(4.30, 0.9, -2.85))
    var porta: Dictionary = _main._portas["entrada"]
    var pivo := porta["pivo"] as Node3D
    f2 = f2 and _main._alternar_porta("entrada")
    _main._alternar_pausa()
    var rot_pausa := pivo.rotation.y
    await get_tree().create_timer(0.5).timeout
    f2 = f2 and get_tree().paused \
        and absf(pivo.rotation.y - rot_pausa) < 0.001
    _main._alternar_pausa()
    f2 = f2 and not get_tree().paused and await _esperar_teste(
        func() -> bool: return absf(
            pivo.rotation.y - rot_pausa) > 0.05)
    _main._alternar_porta("entrada")
    await get_tree().create_timer(0.9).timeout
    print("TESTE_FECHAMENTO_D_UI_INPUT painel_menu_teclas=",
        f2, " ", "OK" if f2 else "FALHOU")
    # 3) anti-farm residual: banho toggle, cafe, devolucao
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    mae["estresse"] = 50.0
    _jogador.ir_para(Vector3(6.05, 0.05, -2.10),
        Vector3(6.05, 0.8, -2.65))
    _main._casa._interativos["banheiro_chuveiro"]["ligado"] \
        = true
    _poll_interacoes(4.0)
    var estresse_banho := float(mae["estresse"])
    _main._casa._interativos["banheiro_chuveiro"]["ligado"] \
        = false
    _poll_interacoes(0.016)
    _main._casa._interativos["banheiro_chuveiro"]["ligado"] \
        = true
    _poll_interacoes(4.0)
    var f3: bool = estresse_banho <= 44.01 \
        and absf(float(mae["estresse"]) - estresse_banho) < 0.01
    _main._casa._interativos["banheiro_chuveiro"]["ligado"] \
        = false
    mae["fome"] = 80.0
    mae["estresse"] = 10.0
    var ganhos: Array = []
    for i in 4:
        mae["energia"] = 30.0
        _cafe_timer = 0.0
        _terminar_cafe()
        ganhos.append(float(mae["energia"]) - 30.0)
    f3 = f3 and float(ganhos[1]) <= 7.51 \
        and float(ganhos[2]) <= 3.76 \
        and absf(float(ganhos[3])) < 0.01 \
        and float(mae["estresse"]) >= 21.9
    _limpar_dividas_teste()
    mae["estresse"] = 50.0
    _devolucoes_dia = 0
    _devolucao_filho("bem")
    var dev1 := float(mae["estresse"])
    _devolucao_filho("bem")
    var dev2 := float(mae["estresse"])
    _devolucao_filho("bem")
    _devolucao_filho("bem")
    f3 = f3 and absf(dev1 - 44.0) < 0.01 \
        and absf(dev2 - 41.0) < 0.01 \
        and absf(float(mae["estresse"]) - 39.5) < 0.01
    _filho.ir_para_ponto(Vector2(2.60, 2.80),
        Vector2(2.05, 2.80))
    _jogador.ir_para(Vector3(2.05, 0.05, -2.80),
        Vector3(2.60, 0.8, -2.80))
    _cooldowns.erase("colo")
    f3 = f3 and _pegar_colo()
    _soltar_colo()
    _filho.definir_ativo(false)
    f3 = f3 and _cooldown_restante("colo") > 30.0 \
        and not _pegar_colo()
    print("TESTE_FECHAMENTO_D_ANTI_FARM banho_cafe_colo=",
        f3, " ganhos_cafe=", ganhos, " ",
        "OK" if f3 else "FALHOU")
    # 4) apresentavel/casa_visita nao nascem cumpridas;
    # visita em conversa e objeto do filho ao fechar
    _limpar_dividas_teste()
    iniciar_campanha()
    dia = 2
    _comecar_dia(false)
    _preparar_dia_teste(600.0)
    var f4_etapas := {}
    var f4: bool = float(mae["beleza"]) < 65.0
    f4_etapas["beleza_baixa"] = f4
    _checar_expectativas()
    f4_etapas["apresentavel_pendente"] = \
        _exp_estado("apresentavel") == "pendente"
    f4 = f4 and f4_etapas["apresentavel_pendente"]
    mae["beleza"] = 65.0
    _checar_expectativas()
    f4_etapas["apresentavel_cumprida"] = \
        _exp_estado("apresentavel") == "cumprida"
    f4 = f4 and f4_etapas["apresentavel_cumprida"]
    dia = 3
    _comecar_dia(false)
    _preparar_dia_teste(900.0)
    # Pre-condicao deterministica (integracao colo/camera
    # 2026-12-28): o check assumia que limpar as dividas
    # bastava p/ org >= 85, mas a organizacao ganhou
    # termos novos (tigela vazia -5, quebra do dia 2 -8,
    # mancha -4, louca na pia) e o estado vazado decidia
    # o limiar (org=83 sempre, 75 na suite completa -- nao
    # era sorteio nem regressao). Casa limpa de verdade +
    # 2 dividas proprias: org 82 pendente -> 100 cumprida,
    # limiar intacto.
    _limpar_dividas_teste()
    _lavar_pratos()
    _main._fase_a.definir_tigela_gato(true)
    gato_nec["caixa"] = 0.0
    if _gato_lixo_quebra:
        _gato_lixo_quebra.definir_lixo(0.0)
        if _gato_lixo_quebra.quebra_atual() != "":
            _gato_lixo_quebra._consertar("teste")
    if _main._casa:
        _main._casa.limpar_sujeiras()  # K5: sem no/mancha
    _criar_divida("brinquedo", "brinquedo no chão",
        "sala", Vector3(2.0, 0.06, -3.0),
        Color(0.8, 0.4, 0.2), Vector3(0.3, 0.15, 0.3))
    _criar_divida("roupa", "roupa no chão",
        "quarto_principal", Vector3(7.0, 0.06, -4.0),
        Color(0.4, 0.5, 0.8), Vector3(0.35, 0.1, 0.3))
    var org_antes := organizacao()
    f4_etapas["org_antes_menor85"] = org_antes < 85.0
    f4 = f4 and f4_etapas["org_antes_menor85"]
    _checar_expectativas()
    var exp_antes := _exp_estado("casa_visita")
    f4_etapas["casa_visita_pendente"] = \
        exp_antes == "pendente"
    f4 = f4 and f4_etapas["casa_visita_pendente"]
    _limpar_dividas_teste()
    _checar_expectativas()
    var org_depois := organizacao()
    var exp_depois := _exp_estado("casa_visita")
    f4_etapas["org_depois_maior85"] = org_depois >= 85.0
    f4_etapas["casa_visita_cumprida"] = \
        exp_depois == "cumprida"
    f4 = f4 and f4_etapas["org_depois_maior85"] \
        and f4_etapas["casa_visita_cumprida"]
    if not f4:
        print("EXPECTATIVAS_DEBUG beleza=",
            mae["beleza"], " org_antes=", org_antes,
            " exp_antes=", exp_antes,
            " org_depois=", org_depois,
            " exp_depois=", exp_depois,
            " dividas=", dividas.size(),
            " louca_pia=", _pratos_sujos_na_pia(),
            " tigela_cheia=",
            _main._fase_a.tigela_gato_cheia(),
            " caixa_gato=", gato_nec.get("caixa", 0.0),
            " peso_lixo=",
            _gato_lixo_quebra.peso_organizacao()
                if _gato_lixo_quebra else -1.0,
            " peso_mancha=",
            _main._casa.peso_organizacao()
                if _main._casa else -1.0)
    # visita vazada de check anterior (f1/f2) fazia a
    # campainha recusar -- setup honesto, sem afrouxar:
    # a campainha nova ainda tem que tocar de verdade
    if _main._visita.ativo():
        _main._visita.cancelar()
    f4_etapas["visita_ativa_antes"] = \
        _main._visita.ativo()
    f4_etapas["campainha"] = \
        _main._visita.tocar_campainha("visita_f1")
    f4 = f4 and f4_etapas["campainha"]
    _main._visita._estado = "conversa_dentro"
    _objeto_filho_t = 50.0
    _fechar_dia(false)
    var tem_brinquedo := false
    for d in dividas:
        if String(d["tipo"]) == "brinquedo":
            tem_brinquedo = true
    f4 = f4 and estado == "leitura" \
        and "visita ainda em conversa ao fechar o dia" \
            in feito_dia \
        and "objeto do filho virou bagunça na noite" \
            in feito_dia \
        and tem_brinquedo and _objeto_filho_t == 0.0 \
        and leitura_texto().contains("brinquedo")
    if not f4:
        print("LIMIAR_DEBUG etapas=", f4_etapas,
            " org=", organizacao(),
            " estado=", estado, " feito=", feito_dia,
            " objeto_t=", _objeto_filho_t,
            " visita_estado=", _main._visita.estado(),
            " leitura_tem_brinquedo=",
            leitura_texto().contains("brinquedo"),
            " dividas_tipos=",
            dividas.map(func(d): return d["tipo"]))
    if _main._visita.ativo():
        _main._visita.cancelar()
    _limpar_dividas_teste()
    print("TESTE_FECHAMENTO_D_EXPECTATIVAS limiar_visita=",
        f4, " org=", int(organizacao()), " ",
        "OK" if f4 else "FALHOU")



## ---------- checks onda 1 lista 3: K37 cafe + K35 ritual ----------
func _testar_onda1_cafe_ritual() -> void:
    _limpar_dividas_teste()
    get_tree().paused = false
    # K37: cafe segura a queda por um bloco (1/4 de 6/h)
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    mae["energia"] = 60.0
    mae["fome"] = 80.0
    mae["estresse"] = 0.0
    _terminar_cafe()
    var energia_cafe := float(mae["energia"])
    avancar_minutos_jogo(60.0)
    var k37: bool = cafe_segurando() \
        and energia_cafe - float(mae["energia"]) <= 1.51 \
        and cobranca_cafe_noite() == 4.0
    # sem cafe bocejo mais cedo (55); com cafe segurando, nao
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    mae["energia"] = 54.0
    avancar_minutos_jogo(1.0)
    k37 = k37 and _bocejos_dia >= 1
    _cafe_dia = 1
    _cafe_segura_ate_min = hora_min + 120.0
    _bocejos_dia = 0
    _proximo_bocejo_min = 0.0
    mae["energia"] = 54.0
    avancar_minutos_jogo(1.0)
    k37 = k37 and _bocejos_dia == 0
    # cobranca: repetido + tarde sobe, com teto; sem cafe zero
    _cafe_dia = 3
    _cafe_ultimo_min = 1080.0
    k37 = k37 and cobranca_cafe_noite() == 12.0
    _cafe_dia = 0
    k37 = k37 and cobranca_cafe_noite() == 0.0
    # fechar o dia cobra no sono e a leitura conta
    iniciar_campanha()
    _preparar_dia_teste(1200.0)
    _cafe_dia = 1
    _cafe_ultimo_min = 960.0
    var delta_antes := _energia_amanha_delta
    _fechar_dia(false)
    k37 = k37 and estado == "leitura" \
        and _energia_amanha_delta <= delta_antes - 4.0 \
        and leitura_texto().contains("cobra no sono")
    proximo_dia()
    k37 = k37 and float(mae["energia"]) < 70.0
    print("TESTE_ONDA1_K37_CAFE segura_bocejo_cobra=", k37,
        " energia_amanha=", int(mae["energia"]), " ",
        "OK" if k37 else "FALHOU")
    # K35: ritual incompleto le do estado real
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(1200.0)
    if _porta_entrada_aberta():
        _main._alternar_porta("entrada")
        await get_tree().create_timer(0.9).timeout
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _gato.posicionar(Vector2(2.0, 2.0), 0.0,
        Vector2(2.0, 2.4), &"sentar", 1.0)
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo, comodo == "sala")
    var ritual := ritual_fechar_casa()
    var k35: bool = not ritual["completo"] \
        and not ritual["porta"] and not ritual["luzes"] \
        and ritual["gato"] and not ritual["filho"] \
        and (ritual["luzes_acesas"] as Array) == ["sala"]
    # T junto da porta tranca (checklist diegetico, sem tela)
    _jogador.ir_para(Vector3(0.60, 0.05, -1.05),
        Vector3(0.04, 0.9, -1.05))
    k35 = k35 and String(_acao_contextual().get("tipo", "")) \
        == "trancar_porta"
    await _main._apertar_tecla(KEY_T)
    k35 = k35 and _porta_trancada \
        and bool(ritual_fechar_casa()["porta"])
    var salvo := estado_save()
    k35 = k35 and bool(salvo.get("porta_trancada", false)) \
        and salvo.has("cafe_segura_ate_min") \
        and salvo.has("luzes_acesas_ao_fechar")
    # completa: luzes apagadas + filho na cama
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo, false)
    var cama: Dictionary = _main._pecas["cama_casal"]
    _filho.forcar_dormindo(
        (cama["no"] as Node3D).global_position,
        float(cama["yaw"]))
    k35 = k35 and bool(ritual_fechar_casa()["completo"])
    _fechar_dia(false)
    k35 = k35 and leitura_texto().contains("casa fechada") \
        and _luzes_acesas_ao_fechar == 0 \
        and "fechou a casa pra noite" in feito_dia
    # incompleto na leitura + gancho K32 (luz anotada)
    proximo_dia()
    _preparar_dia_teste(1200.0)
    _porta_trancada = false
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _gato.posicionar(Vector2(-2.0, 1.0), 0.0,
        Vector2(-1.0, 1.0), &"sentar", 1.0)
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo,
            comodo in ["sala", "cozinha"])
    _fechar_dia(false)
    k35 = k35 and leitura_texto().contains("Fechar a casa:") \
        and leitura_texto().contains("faltou:") \
        and leitura_texto().contains("gato pra dentro") \
        and leitura_texto().contains("luz acesa anotada") \
        and _luzes_acesas_ao_fechar == 2
    print("TESTE_ONDA1_K35_RITUAL checklist_leitura_gancho=",
        k35, " luzes_acesas=", _luzes_acesas_ao_fechar, " ",
        "OK" if k35 else "FALHOU")
    # restaura p/ o resto da suite: luzes acesas, gato dentro,
    # porta fechada e destrancada, filho de pe
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo, true)
    _porta_trancada = false
    _gato.posicionar(Vector2(2.0, 2.0), 0.0,
        Vector2(2.0, 2.4), &"sentar", 1.0)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _limpar_dividas_teste()


## ---------- check K32 lista 3: conta pelo celular ----------
func _testar_k32_conta_celular() -> void:
    get_tree().paused = false
    # snapshot p/ restaurar TUDO no fim (saldo, dia, conta,
    # expectativas, modulos...) e nao contaminar a suite
    var snapshot := estado_save()
    var luzes_snapshot: Dictionary = \
        _main._luz_acesa.duplicate()
    _limpar_dividas_teste()
    # campanha nova: pacote inicial pago, boleto dia 4/7
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    var e := conta_estado()
    var k32: bool = dia == 1 \
        and saldo == SALDO_INICIAL - DESPESAS_MES \
        and not bool(e["ativa"]) \
        and int(e["chegada_dia"]) == 4 \
        and int(e["vencimento_dia"]) == 7 \
        and int(e["total"]) == 500 \
        and not bool(e["pode_pagar"])
    var cedo := pagar_conta_celular()
    k32 = k32 and not bool(cedo["ok"]) \
        and saldo == SALDO_INICIAL - DESPESAS_MES
    # noite do dia 3: 2 luzes acesas somam 10 e a leitura
    # avisa que o boleto chega amanha
    dia = 3
    _comecar_dia(false)
    _preparar_dia_teste(1200.0)
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo,
            comodo in ["sala", "cozinha"])
    _fechar_dia(false)
    k32 = k32 and _conta_luz_acumulada == 10 \
        and leitura_texto().contains("chega amanhã") \
        and leitura_texto().contains("Saldo: ") \
        and not leitura_texto().contains("%d")
    # manha do dia 4: chegou, vence dia 7, total 510
    proximo_dia()
    e = conta_estado()
    k32 = k32 and dia == 4 and bool(e["ativa"]) \
        and not bool(e["atrasada"]) \
        and int(e["total"]) == 510 and int(e["luz"]) == 10 \
        and bool(e["pode_pagar"]) \
        and String(e["texto_curto"]).contains("R$ 510") \
        and String(e["texto_curto"]).contains("vence dia 7") \
        and String(e["texto"]).contains("água") \
        and String(e["texto"]).contains(
            "produtos infantis") \
        and String(e["texto"]).contains(
            "sem valor por categoria") \
        and _conta_aviso_manha.contains("Chegou a conta")
    atualizar_celular_agora()
    k32 = k32 and _celular_assinatura.contains(
        conta_assinatura())
    # sem saldo: recusa legivel, saldo nao fica negativo
    saldo = 100
    var sem_saldo := pagar_conta_celular()
    k32 = k32 and not bool(sem_saldo["ok"]) \
        and saldo == 100 \
        and String(sem_saldo["motivo"]).contains(
            "Saldo insuficiente") \
        and bool(conta_estado()["ativa"])
    # com saldo: paga um toque, luz zera, proximo 11/14
    saldo = 1000
    var pago := pagar_conta_celular()
    e = conta_estado()
    k32 = k32 and bool(pago["ok"]) \
        and int(pago["total"]) == 510 \
        and int(pago["saldo"]) == 490 and saldo == 490 \
        and not bool(e["ativa"]) \
        and int(e["chegada_dia"]) == 11 \
        and int(e["vencimento_dia"]) == 14 \
        and int(e["luz"]) == 0
    # luz da noite depois de pagar conta pro proximo ciclo
    _preparar_dia_teste(1200.0)
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo, comodo == "sala")
    _fechar_dia(false)
    k32 = k32 and _conta_luz_acumulada == 5 \
        and leitura_texto().contains("paga hoje")
    proximo_dia()  # dia 5, boleto ainda nao chegou
    k32 = k32 and dia == 5 \
        and not bool(conta_estado()["ativa"])
    # dia do vencimento inteiro e pagavel, sem multa
    dia = 14
    _comecar_dia(false)
    e = conta_estado()
    k32 = k32 and bool(e["ativa"]) \
        and not bool(e["atrasada"]) \
        and int(e["multa"]) == 0 and int(e["juros"]) == 0 \
        and int(e["total"]) == 505 \
        and _conta_aviso_manha.contains("Hoje vence")
    # atraso: multa unica 50 + juros 5/dia, expectativa
    # unica enquanto nao pagar, sem empilhar outro boleto
    dia = 15
    _comecar_dia(false)
    e = conta_estado()
    var n_expectativa := 0
    for exp in expectativas:
        if String(exp.get("id", "")) == "conta_atrasada" \
                and String(exp.get("estado", "")) \
                == "pendente":
            n_expectativa += 1
    k32 = k32 and bool(e["atrasada"]) \
        and int(e["dias_atraso"]) == 1 \
        and int(e["multa"]) == 50 and int(e["juros"]) == 5 \
        and int(e["total"]) == 560 \
        and n_expectativa == 1 \
        and _conta_aviso_manha.contains("ATRASADA")
    dia = 17
    _comecar_dia(false)
    e = conta_estado()
    n_expectativa = 0
    for exp in expectativas:
        if String(exp.get("id", "")) == "conta_atrasada" \
                and String(exp.get("estado", "")) \
                == "pendente":
            n_expectativa += 1
    k32 = k32 and int(e["dias_atraso"]) == 3 \
        and int(e["multa"]) == 50 and int(e["juros"]) == 15 \
        and int(e["total"]) == 570 \
        and int(e["chegada_dia"]) == 11 \
        and int(e["vencimento_dia"]) == 14 \
        and n_expectativa == 1
    # save/load roundtrip do boleto atrasado
    saldo = 2000
    var salvo := estado_save()
    k32 = k32 and salvo.has("conta_casa") \
        and int(salvo["conta_casa"]["vencimento_dia"]) == 14 \
        and int(salvo["conta_casa"]["luz_acumulada"]) == 5
    dia = 1
    saldo = 0
    _reiniciar_conta()
    aplicar_estado_save(salvo)
    e = conta_estado()
    k32 = k32 and dia == 17 and saldo == 2000 \
        and bool(e["atrasada"]) and int(e["total"]) == 570
    # pagar atrasada: proximo da grade depois de hoje (21)
    pago = pagar_conta_celular()
    e = conta_estado()
    var expectativa_aberta := false
    for exp in expectativas:
        if String(exp.get("id", "")) == "conta_atrasada" \
                and String(exp.get("estado", "")) \
                == "pendente":
            expectativa_aberta = true
    k32 = k32 and bool(pago["ok"]) \
        and int(pago["total"]) == 570 \
        and int(pago["saldo"]) == 1430 \
        and int(e["chegada_dia"]) == 18 \
        and int(e["vencimento_dia"]) == 21 \
        and not bool(e["ativa"]) \
        and not expectativa_aberta
    # teto da luz: 48 + todas acesas nao passa de 50
    _conta_luz_acumulada = 48
    _preparar_dia_teste(1200.0)
    for comodo in _main._luz_acesa:
        _main._definir_luz(comodo, true)
    _fechar_dia(false)
    k32 = k32 and _conta_luz_acumulada == 50
    # migracao de save antigo sem a chave: dia >= 4 chega
    # hoje e vence em 3 dias, nunca nasce atrasado
    var antigo := estado_save()
    antigo.erase("conta_casa")
    antigo["dia"] = 10
    aplicar_estado_save(antigo)
    e = conta_estado()
    k32 = k32 and bool(e["ativa"]) \
        and not bool(e["atrasada"]) \
        and int(e["chegada_dia"]) == 10 \
        and int(e["vencimento_dia"]) == 13 \
        and int(e["luz"]) == 0 and int(e["total"]) == 500
    antigo["dia"] = 2
    aplicar_estado_save(antigo)
    e = conta_estado()
    k32 = k32 and not bool(e["ativa"]) \
        and int(e["chegada_dia"]) == 4 \
        and int(e["vencimento_dia"]) == 7
    # campanha nova zera a conta de novo
    iniciar_campanha()
    e = conta_estado()
    k32 = k32 and dia == 1 \
        and saldo == SALDO_INICIAL - DESPESAS_MES \
        and not bool(e["ativa"]) and int(e["luz"]) == 0 \
        and int(e["chegada_dia"]) == 4 \
        and int(e["vencimento_dia"]) == 7
    print("TESTE_K32_CONTA_CELULAR chegada_pagar_atraso_",
        "luz_save_migracao=", k32, " dia=", dia,
        " saldo=", saldo, " ", "OK" if k32 else "FALHOU")
    # restaura o estado de entrada p/ o resto da suite
    _limpar_dividas_teste()
    aplicar_estado_save(snapshot)
    for comodo in luzes_snapshot:
        _main._definir_luz(comodo,
            bool(luzes_snapshot[comodo]))
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _atualizar_celular(true)


## ---------- checks onda 2 lista 3: K30/K31/K36 ----------
func _testar_onda2_chuva_lista_tempo() -> void:
    _limpar_dividas_teste()
    get_tree().paused = false
    # K30: dia de chuva deterministico (dia 3 chove, 1 nao),
    # luz cai/cinzenta, particulas no teto, som chuva.ogg do
    # Lukas em loop, sujeira
    var k30: bool = _onda2 != null \
        and not _onda2.dia_de_chuva(1) \
        and _onda2.dia_de_chuva(3) \
        and _onda2.particulas_total() > 0 \
        and _onda2.particulas_total() <= 60
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    _onda2.forcar_chuva(0)
    if _main._direcao_luz:
        _main._direcao_luz.aplicar_hora(10.0)
    var sol := _main.get_node_or_null("Sol") \
        as DirectionalLight3D
    var sol_seco := sol.light_energy if sol else 0.0
    _onda2.forcar_chuva(1)
    if _main._direcao_luz:
        _main._direcao_luz.aplicar_hora(10.0)
    _onda2.aplicar_luz_chuva()
    k30 = k30 and _onda2.chuva_ativa() \
        and sol != null and sol.light_energy < sol_seco * 0.7 \
        and sol.light_color.b >= sol.light_color.r
    await get_tree().create_timer(0.6).timeout
    # chuva.ogg do Lukas tocando (segue a presenca do arquivo;
    # o ruido gerado removido nao volta)
    k30 = k30 and _onda2.som_chuva_tocando() \
        == Audio.tem_som("chuva")
    # sujeira: higiene do filho sobe mais rapido na chuva e
    # a entrada ganha a divida das pegadas ao comecar o dia
    for k in filho_nec:
        filho_nec[k] = 10.0
    mae["higiene"] = 80.0
    avancar_minutos_jogo(60.0)
    var higiene_chuva := float(filho_nec["higiene"])
    _onda2.forcar_chuva(0)
    for k in filho_nec:
        filho_nec[k] = 10.0
    avancar_minutos_jogo(60.0)
    k30 = k30 and higiene_chuva \
        > float(filho_nec["higiene"]) + 2.0
    _onda2.forcar_chuva(1)
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    var pegadas := false
    for d in dividas:
        if String(d["tipo"]) == "molhado":
            pegadas = true
    k30 = k30 and pegadas
    _onda2.forcar_chuva(-1)
    print("TESTE_ONDA2_K30_CHUVA luz_som_lukas_sujeira_particulas=",
        k30, " particulas=", _onda2.particulas_total(),
        " sol_seco=", snappedf(sol_seco, 0.01), " ",
        "OK" if k30 else "FALHOU")
    # K31: leite acabou -> lista do celular; na cestinha
    # marca ✓; guardou em casa -> sai da lista sozinho
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    var pedidos = _main._pedidos
    var leite: Dictionary = _main._rotina.item("leite")
    var leite_antes := leite.duplicate()
    leite["local"] = "consumida"
    leite["porcoes"] = 0
    (leite["no"] as Node3D).visible = false
    var ids_lista: Array = []
    for item in _onda2.lista_compras():
        ids_lista.append(String(item["id"]))
    var k31: bool = "leite" in ids_lista \
        and _onda2.texto_lista_celular().contains("leite") \
        and _onda2.marca_lista("leite", {}) \
            .begins_with("☐") \
        and _onda2.marca_lista("leite", {"leite": 1}) \
            .begins_with("✓") \
        and _onda2.texto_lista_mercado({"leite": 1}) \
            .contains("✓ leite")
    _atualizar_celular(true)
    k31 = k31 and _main._hud_nova.tarefas_texto() \
        .contains("Lista de compras")
    pedidos.estoque_adicionar("leite", 1, "geladeira")
    ids_lista.clear()
    for item in _onda2.lista_compras():
        ids_lista.append(String(item["id"]))
    k31 = k31 and not ("leite" in ids_lista)
    # restaura o leite como estava p/ o resto da suite
    leite["local"] = leite_antes["local"]
    leite["porcoes"] = leite_antes["porcoes"]
    leite["estado"] = leite_antes["estado"]
    (leite["no"] as Node3D).visible = true
    print("TESTE_ONDA2_K31_LISTA celular_mercado_estoque=",
        k31, " lista=", _onda2.texto_lista_celular(), " ",
        "OK" if k31 else "FALHOU")
    # K36: cha na janela recupera sem produzir, repetido
    # rende menos, filho em crise rouba antes e no meio
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(1020.0)
    _limpar_dividas_teste()  # brinquedo do dia 1 perto da
    # janela sequestraria o T (divida vem antes do hobby)
    expectativas.clear()  # prazo vencido as 17:00 cobraria
    cobrancas_amanha.clear()  # saldo/estresse no meio
    for k in filho_nec:
        filho_nec[k] = 10.0
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.20, 0.60))
    _filho.definir_ativo(false)
    _jogador.ir_para(Vector3(2.20, 0.05, -0.95),
        Vector3(2.20, 1.20, 0.40))
    mae["estresse"] = 60.0
    mae["energia"] = 50.0
    # guardas de input limpas (teste anterior pode deixar
    # celular/inventario aberto) e evento aleatorio longe:
    # o T tem que chegar na logica de verdade
    _main._celular_interativo = false
    _main._fase_a.definir_celular_visivel(false)
    if _main._inventario:
        _main._inventario.visible = false
    _telefone.clear()
    _escolha.clear()
    _evento_timer = 9999.0
    var saldo_antes := saldo
    var descanso_antes := descanso_real
    var acao := _acao_contextual()
    var k36: bool = String(acao.get("tipo", "")) \
        == "tempo_dela" \
        and String(acao.get("id", "")) == "cha_janela"
    await _main._apertar_tecla(KEY_T)
    k36 = k36 and not _canal.is_empty() \
        and String(_canal.get("tipo", "")) == "tempo_dela"
    _concluir_canal(_canal.duplicate())
    _canal.clear()
    k36 = k36 and float(mae["estresse"]) <= 52.0 \
        and float(mae["energia"]) >= 54.0 \
        and descanso_real >= descanso_antes + 30.0 \
        and saldo == saldo_antes \
        and _onda2.tempo_dela_hoje() == 1
    var estresse_1 := float(mae["estresse"])
    _onda2.concluir_tempo_dela("caderno")
    k36 = k36 and estresse_1 - float(mae["estresse"]) <= 5.0
    # roubo: crise bloqueia o prompt e corta o canal
    filho_nec["atencao"] = 95.0
    acao = _acao_contextual()
    k36 = k36 and String(acao.get("rotulo", "")) \
        .contains("roubado")
    filho_nec["atencao"] = 10.0
    _iniciar_canal("tempo_dela", "tomando um chá na janela",
        _onda2.DURACAO_TEMPO_DELA, "cha_janela")
    filho_nec["atencao"] = 95.0
    _poll_interacoes(0.016)
    k36 = k36 and _canal.is_empty() \
        and _onda2.tempo_dela_roubado_hoje() >= 1
    filho_nec["atencao"] = 10.0
    _fechar_dia(false)
    k36 = k36 and leitura_texto().contains("Tempo dela:")
    var salvo := estado_save()
    k36 = k36 and (salvo.get("onda2", {}) as Dictionary) \
        .has("tempo_dela_dia")
    print("TESTE_ONDA2_K36_TEMPO_DELA recupera_rouba_leitura=",
        k36, " estresse=", int(mae["estresse"]),
        " energia=", int(mae["energia"]),
        " vezes=", _onda2.tempo_dela_hoje(),
        " roubado=", _onda2.tempo_dela_roubado_hoje(), " ",
        "OK" if k36 else "FALHOU")
    _limpar_dividas_teste()


## Onda 2 (K21+K22+K29): nao so na frente, excesso cobra,
## incentivo responde/repara, pesadelo sorteia com livro
## preto e acalma com incentivo e com colo.
func _testar_onda2_nao_incentivo_pesadelo() -> void:
    _limpar_dividas_teste()
    get_tree().paused = false
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    _filho.definir_ativo(false)
    filho_nec["atencao"] = 40.0
    # K21 longe: nao registra
    _filho.ir_para_ponto(Vector2(3.55, 2.35),
        Vector2(0.70, 3.10))
    _jogador.ir_para(Vector3(0.70, 0.05, -3.10),
        Vector3(3.55, 0.9, -2.35))
    var k21: bool = not _repreender_filho() \
        and _filho.repreensoes() == 0
    # K21 de costas (ele virado p/ leste, mae a oeste): nao
    _filho.ir_para_ponto(Vector2(3.55, 2.35),
        Vector2(4.30, 2.35))
    _jogador.ir_para(Vector3(2.30, 0.05, -2.35),
        Vector3(3.55, 0.9, -2.35))
    k21 = k21 and not _repreender_filho() \
        and _filho.repreensoes() == 0
    # K21 de frente: registra, pose+rosto dela, ele murcha
    _filho.ir_para_ponto(Vector2(3.55, 2.35),
        Vector2(2.30, 2.35))
    k21 = k21 and _repreender_filho() \
        and _filho.repreensoes() == 1 \
        and _jogador.expressao_atual() == &"brava_contida" \
        and _filho.expressao_atual() == &"manhoso"
    # K21 excesso: 3a seguida cobra (bravo + afasta + espera)
    for i in 2:
        _cooldowns.erase("nao")
        _filho.ir_para_ponto(Vector2(3.55, 2.35),
            Vector2(2.30, 2.35))
        _jogador.ir_para(Vector3(2.30, 0.05, -2.35),
            Vector3(3.55, 0.9, -2.35))
        k21 = k21 and _repreender_filho()
    k21 = k21 and _filho.repreensoes() == 3 \
        and _filho.expressao_atual() == &"bravo" \
        and _filho._espera_seguir > 0.0
    print("TESTE_ONDA2_K21_NAO_PRESENCA longe_costas_frente_"
        + "excesso=", k21, " vezes=", _filho.repreensoes(),
        " ", "OK" if k21 else "FALHOU")
    # K22 incentivo: rosto novo, ele alivia, repara repreensao
    var atencao_antes := float(filho_nec["atencao"])
    var k22: bool = _incentivar_filho() \
        and _jogador.expressao_atual() == &"incentivo" \
        and _filho.expressao_atual() == &"aliviado" \
        and _filho.repreensoes() == 2 \
        and float(filho_nec["atencao"]) < atencao_antes
    # incentivo de longe nao chega (>3,2 m)
    _cooldowns.erase("incentivo")
    _jogador.ir_para(Vector3(0.55, 0.05, -0.55),
        Vector3(3.55, 0.9, -2.35))
    k22 = k22 and not _incentivar_filho()
    print("TESTE_ONDA2_K22_INCENTIVO rosto_resposta_repara=",
        k22, " ", "OK" if k22 else "FALHOU")
    # K29 chance: livro preto aumenta
    livro_preto_hoje = false
    filho_nec["atencao"] = 40.0
    var chance_sem := chance_pesadelo()
    registrar_livro_preto()
    var k29_etapas := {}
    var k29: bool = chance_pesadelo() >= chance_sem + 0.34
    k29_etapas["chance"] = k29
    # K29 dispara a noite com ele dormindo e acalma no P
    _preparar_dia_teste(1200.0)
    var cama: Dictionary = _main._pecas["cama_casal"]
    var centro: Vector3 = (cama["no"] as Node3D).global_position
    _filho.forcar_dormindo(centro, float(cama["yaw"]))
    _filho_dorme_ate_min = 9999.0  # sono da noite (canal)
    _pesadelo_sorteado = true
    _pesadelo_dispara_min = hora_min
    avancar_minutos_jogo(1.0)
    k29_etapas["dispara"] = _pesadelo_ativo \
        and _filho.em_pesadelo()
    k29 = k29 and k29_etapas["dispara"]
    _filho.definir_ativo(true)
    _filho._dormir_timer = 0.01
    await get_tree().create_timer(0.4).timeout
    k29_etapas["fase_chorando"] = \
        _filho.fase_dormir() == "pesadelo" \
        and _filho.expressao_atual() == &"chorando"
    k29 = k29 and k29_etapas["fase_chorando"]
    # mae na frente dele ao lado da cama incentiva/acolhe
    var lado: Vector3 = _filho.global_position
    _jogador.ir_para(lado + Vector3(-1.1, 0.05, 0.0),
        lado + Vector3(0, 0.7, 0))
    _filho.ir_para_ponto(
        Vector2(lado.x, -lado.z),
        Vector2(lado.x - 1.1, -lado.z))
    _filho._dormir_fase = "pesadelo"
    _filho.estado = "pesadelo"
    _filho._pesadelo = true  # ir_para_ponto limpou a flag
    _cooldowns.erase("incentivo")
    k29_etapas["incentiva"] = _incentivar_filho()
    k29_etapas["acalma_incentivo"] = not _pesadelo_ativo \
        and not _filho.em_pesadelo() \
        and _filho.fase_dormir() in ["andando_cama",
            "deitando", "dormindo"]
    k29 = k29 and k29_etapas["incentiva"] \
        and k29_etapas["acalma_incentivo"]
    # K29 colo: relaxa no colo e ao soltar volta pra cama
    _filho.forcar_dormindo(centro, float(cama["yaw"]))
    k29_etapas["forcar2"] = forcar_pesadelo()
    k29 = k29 and k29_etapas["forcar2"]
    _filho._dormir_timer = 0.01
    await get_tree().create_timer(0.4).timeout
    lado = _filho.global_position
    _jogador.ir_para(lado + Vector3(-0.9, 0.05, 0.0),
        lado + Vector3(0, 0.7, 0))
    _cooldowns.erase("colo")
    k29_etapas["pegar_colo"] = _pegar_colo()
    k29 = k29 and k29_etapas["pegar_colo"]
    _colo_t = 5.0
    _poll_pesadelo(0.1)
    k29_etapas["relaxa_colo"] = _pesadelo_relaxou_colo \
        and _filho.expressao_atual() == &"aliviado"
    k29 = k29 and k29_etapas["relaxa_colo"]
    _soltar_colo()
    k29_etapas["solta_volta_cama"] = \
        not _pesadelo_ativo \
        and _filho.fase_dormir() in ["andando_cama",
            "deitando", "dormindo"]
    k29 = k29 and k29_etapas["solta_volta_cama"]
    var salvo := estado_save()
    k29 = k29 and bool(salvo.get("livro_preto_hoje", false)) \
        and salvo.has("pesadelo_sorteado")
    if not k29:
        print("K29_DEBUG etapas=", k29_etapas,
            " chance_sem=", chance_sem,
            " chance_com=", chance_pesadelo(),
            " pesadelo_ativo=", _pesadelo_ativo,
            " filho_pesadelo=", _filho.em_pesadelo(),
            " fase=", _filho.fase_dormir(),
            " expressao=", _filho.expressao_atual(),
            " relaxou=", _pesadelo_relaxou_colo,
            " livro=", livro_preto_hoje,
            " salvo_livro=", salvo.get("livro_preto_hoje"),
            " salvo_tem_sorteado=",
            salvo.has("pesadelo_sorteado"))
    print("TESTE_ONDA2_K29_PESADELO chance_dispara_acalma=",
        k29, " pesadelos=", _pesadelos_dia, " ",
        "OK" if k29 else "FALHOU")
    # restaura p/ o resto da suite
    livro_preto_hoje = false
    _pesadelo_ativo = false
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _filho._reacao_t = 0.0
    _jogador.parar_animacao()
    _limpar_dividas_teste()


## ---------- checks onda 3: K15 gato, K34 lixo, K39 quebra ----------
## Soneca/anti-preso andando de verdade (relogio acelerado),
## lixo pelo T real (pegar/carregar/jogar) e gato fucando,
## quebra consertada com tempo e com faz-tudo (visita real).
func _testar_onda3_gato_lixo_quebra() -> void:
    _limpar_dividas_teste()
    get_tree().paused = false
    var mod = _gato_lixo_quebra
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    for k in filho_nec:
        filho_nec[k] = 10.0
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    # porta do quarto principal fechada p/ provar anti-preso
    if _main._portas["quarto_principal"]["aberta"]:
        _main._alternar_porta("quarto_principal")
        await get_tree().create_timer(0.9).timeout
    # K15 auditoria do grafo: ligacoes simetricas e o
    # componente alcancavel da sala nao vaza p/ tras da porta
    var simetrico := true
    for a in _gato.LIGACOES:
        for b in _gato.LIGACOES[a]:
            if not _gato.LIGACOES[b].has(a):
                simetrico = false
    var alc: Dictionary = _gato._alcancaveis("sala_centro")
    var k15: bool = mod != null and simetrico \
        and alc.has("cozinha_oeste") and alc.has("corredor") \
        and not alc.has("quarto_principal") \
        and _gato._espera_perto_de("quarto_principal") \
            == "corredor_norte"
    var k15_etapas := {"grafo": k15}
    Engine.time_scale = 3.0
    # soneca no sol da janela: dorme, Zzz aparece, filho acorda
    _gato.posicionar(Vector2(2.25, 3.05), 0.0,
        Vector2(3.40, 2.80))
    _gato.definir_ativo(true)
    _gato._fila = [{"tipo": "soneca", "ponto": "sala_sul",
        "local": "sol da janela", "espera": 30.0}]
    _gato._acao_iniciada = false
    var espera := 0.0
    while not _gato.esta_dormindo() and espera < 20.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    k15 = k15 and _gato.esta_dormindo() \
        and _gato.soneca_local == "sol da janela" \
        and _gato.estado == "dormindo" \
        and _gato._zzz.visible
    k15_etapas["soneca_sol"] = _gato.esta_dormindo() \
        and _gato.soneca_local == "sol da janela"
    var acordadas_antes: int = _gato.acordadas_filho
    _filho.ir_para_ponto(Vector2(2.45, 0.60),
        Vector2(2.25, 0.55))
    espera = 0.0
    while _gato.esta_dormindo() and espera < 6.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    k15 = k15 and not _gato.esta_dormindo() \
        and _gato.acordadas_filho > acordadas_antes
    k15_etapas["filho_acorda"] = \
        not _gato.esta_dormindo() \
        and _gato.acordadas_filho > acordadas_antes
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    # cama atras de porta fechada: reserva e o sol, nao a parede
    _gato.posicionar(Vector2(2.25, 3.05), 0.0,
        Vector2(3.40, 2.80))
    _gato._fila = [{"tipo": "soneca",
        "ponto": "quarto_principal", "topo": "cama_topo",
        "local": "cama", "espera": 30.0,
        "reserva": "sala_sul", "espera_reserva": 30.0}]
    _gato._acao_iniciada = false
    espera = 0.0
    while not _gato.esta_dormindo() and espera < 20.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    k15 = k15 and _gato.esta_dormindo() \
        and _gato.soneca_local == "sol da janela" \
        and _gato.global_position.x < 4.5
    # soneca no sofa: sobe, dorme no topo
    _gato.posicionar(Vector2(2.02, 1.50), 0.0,
        Vector2(1.20, 1.50))
    _gato._fila = [{"tipo": "soneca", "ponto": "frente_sofa",
        "topo": "sofa_topo", "local": "sofá", "espera": 30.0,
        "reserva": "sala_sul", "espera_reserva": 30.0}]
    _gato._acao_iniciada = false
    espera = 0.0
    while not _gato.esta_dormindo() and espera < 20.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    k15 = k15 and _gato.esta_dormindo() \
        and _gato.soneca_local == "sofá" \
        and _gato.global_position.y > 0.4
    # anti-preso: ir p/ tras da porta fechada vira espera
    # sentado no corredor, sem atravessar nem travar a fila
    var esperas_antes: int = _gato.esperas_porta
    _gato.posicionar(Vector2(5.00, 3.00), 0.0,
        Vector2(5.00, 4.30))
    _gato._fila = [{"tipo": "ir", "ponto": "quarto_principal",
        "espera": 1.0, "pose": "sentar"}]
    _gato._acao_iniciada = false
    espera = 0.0
    while _gato.esperas_porta <= esperas_antes \
            and espera < 10.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    await get_tree().create_timer(2.0).timeout
    k15 = k15 and _gato.esperas_porta > esperas_antes \
        and _gato.global_position.x < 5.6
    # bugfix bancada (playtest Lukas): tigela cheia com o
    # gato NA bancada — ele desce e vai comer; antes o
    # _descer na frente do comer_tigela fazia o vigia do
    # quer_comer rechamar ir_comer a cada frame e o gato
    # congelava na bancada pra sempre
    _gato.posicionar(Vector2(2.50, 5.60), 0.98,
        Vector2(2.50, 4.50))
    _gato.definir_ativo(true)
    _gato.ir_comer(_main._fase_a.item(
        "tigela_gato")["no"].global_position, 6.0)
    espera = 0.0
    while not _gato.comendo and espera < 40.0:
        await get_tree().create_timer(0.25).timeout
        espera += 0.25
    k15 = k15 and _gato.comendo \
        and _gato.global_position.y < 0.25
    _gato.quer_comer = false
    _gato.comendo = false
    _gato.bebendo = false
    _gato.iniciar_ronda(1)
    Engine.time_scale = 1.0
    _gato.definir_ativo(false)
    if not k15:
        print("K15_DEBUG etapas=", k15_etapas,
            " estado=", _gato.estado,
            " dormindo=", _gato.esta_dormindo(),
            " local=", _gato.soneca_local,
            " pos=", _gato.global_position,
            " comendo=", _gato.comendo,
            " fila=", _gato._fila,
            " ativo=", _gato.ativo,
            " pausado=", get_tree().paused,
            " modal=", _main._modal_aberto(),
            " estado_logica=", estado,
            " zzz=", _gato._zzz.visible)
    print("TESTE_ONDA3_K15_GATO soneca_sol_sofa_reserva_",
        "antipreso_filho_acorda=", k15,
        " sonecas=", _gato.sonecas_feitas,
        " esperas_porta=", _gato.esperas_porta,
        " ", "OK" if k15 else "FALHOU")
    # K34: enche cozinhando + mercado, T pega, carrega, joga
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    for k in filho_nec:
        filho_nec[k] = 10.0
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    mod.aplicar_estado_save({})
    mod.definir_lixo(20.0)
    mod._ao_cozinhar("teste", "cozinhando")
    var k34: bool = mod.nivel_lixo() == 36.0
    mod._ao_mercado_saiu({"arroz": 1, "leite": 1})
    k34 = k34 and mod.nivel_lixo() == 46.0
    _jogador.ir_para(Vector3(1.05, 0.05, -4.55),
        Vector3(0.42, 0.55, -4.70))
    _canal.clear()
    k34 = k34 and String(_acao_contextual().get(
        "tipo", "")) == "pegar_lixo"
    await _main._apertar_tecla(KEY_T)
    await get_tree().create_timer(3.6).timeout
    k34 = k34 and mod.carregando_saco() \
        and mod.nivel_lixo() == 0.0
    # K9: container no canto SE da pracinha (POS_CONTAINER);
    # o check ia ao lugar antigo (-6,9, 4,5) e o T nunca
    # virava jogar_lixo -- saco na mao ainda bloqueava o
    # gato fucar (cascata)
    _jogador.ir_para(mod.POS_CONTAINER
        + Vector3(0.0, 0.05, -1.30),
        mod.POS_CONTAINER + Vector3(0.0, 0.80, 0.0))
    k34 = k34 and String(_acao_contextual().get(
        "tipo", "")) == "jogar_lixo"
    await _main._apertar_tecla(KEY_T)
    await get_tree().create_timer(2.6).timeout
    k34 = k34 and not mod.carregando_saco() \
        and mod._lixos_tirados >= 1
    # esquecido cheira e o gato fuca: vira divida da cozinha
    mod.definir_lixo(92.0)
    k34 = k34 and mod.cheiro_ativo() \
        and mod.peso_organizacao() >= 12.0 \
        and mod.texto_celular().contains("Lixo")
    _gato.posicionar(Vector2(2.25, 3.05), 0.0,
        Vector2(3.40, 2.80))
    _gato.iniciar_ronda(1)
    _gato.definir_ativo(true)
    espera = 0.0
    var fucou := false
    while not fucou and espera < 16.0:
        await get_tree().create_timer(0.4).timeout
        espera += 0.4
        for d in dividas:
            if String(d["tipo"]) == "lixo":
                fucou = true
    k34 = k34 and fucou and mod.nivel_lixo() < 92.0
    _gato.definir_ativo(false)
    if not k34:
        print("K34_DEBUG nivel=", mod.nivel_lixo(),
            " carregando=", mod.carregando_saco(),
            " tirados=", mod._lixos_tirados,
            " acao=", _acao_contextual(),
            " canal=", _canal,
            " jogador=", _jogador.global_position,
            " dividas_tipos=",
            dividas.map(func(d): return d["tipo"]))
    print("TESTE_ONDA3_K34_LIXO enche_pega_carrega_joga_",
        "cheira_gato_fuca=", k34, " nivel=",
        int(mod.nivel_lixo()), " tirados=", mod._lixos_tirados,
        " ", "OK" if k34 else "FALHOU")
    # K39: torneira conserta com tempo (canal real, conclusao
    # direta p/ nao esperar 25 s), lampada apaga o comodo,
    # faz-tudo cobra, vem como visita e conserta na saida
    _limpar_dividas_teste()
    iniciar_campanha()
    _preparar_dia_teste(600.0)
    for k in filho_nec:
        filho_nec[k] = 10.0
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    mod.aplicar_estado_save({})
    var k39: bool = not mod.dia_de_quebra(1) \
        and mod.dia_de_quebra(2)
    mod.forcar_quebra("torneira")
    _jogador.ir_para(Vector3(6.10, 0.05, -1.15),
        Vector3(6.10, 0.85, -0.30))
    _canal.clear()
    k39 = k39 and String(_acao_contextual().get(
        "tipo", "")) == "consertar_quebra"
    await _main._apertar_tecla(KEY_T)
    k39 = k39 and not _canal.is_empty() \
        and String(_canal["tipo"]) == "consertar_quebra"
    _concluir_canal(_canal.duplicate())
    _canal.clear()
    k39 = k39 and mod.quebra_atual() == ""
    mod.forcar_quebra("lampada_cozinha")
    mod._flicker_t = 0.0
    await get_tree().create_timer(0.35).timeout
    var luz_cozinha_apagada := true
    for luz in _main._luzes["cozinha"]:
        if (luz as OmniLight3D).visible:
            luz_cozinha_apagada = false
    k39 = k39 and luz_cozinha_apagada
    mod.concluir_canal("consertar_quebra")
    await get_tree().create_timer(0.2).timeout
    # visible do omni e da direcao_luz (recua de dia);
    # o conserto nao mexe no interruptor (_luz_acesa)
    k39 = k39 and mod.quebra_atual() == "" \
        and bool(_main._luz_acesa["cozinha"])
    if _main._visita and _main._visita.ativo():
        _main._visita.cancelar()
    mod.forcar_quebra("chuveiro")
    var saldo_antes := saldo
    _jogador.ir_para(Vector3(0.60, 0.05, -1.05),
        Vector3(0.04, 0.90, -1.05))
    _canal.clear()
    k39 = k39 and String(_acao_contextual().get(
        "tipo", "")) == "chamar_faztudo"
    await _main._apertar_tecla(KEY_T)
    await get_tree().create_timer(3.6).timeout
    k39 = k39 and mod.profissional_chamado() \
        and saldo == saldo_antes - mod.PRECO_FAZTUDO \
        and _main._visita.ativo() \
        and _main._visita.npc_id().begins_with("faztudo")
    mod._ao_visita_atendida(_main._visita.npc_id())
    _main._visita.cancelar()  # sai: conserto fecha na saida
    await get_tree().create_timer(0.3).timeout
    k39 = k39 and mod.quebra_atual() == "" \
        and not mod.profissional_chamado()
    # save: lixo/quebra atravessam; save velho recomeca
    mod.definir_lixo(64.0)
    mod.forcar_quebra("torneira")
    var salvo := estado_save()
    k39 = k39 and salvo.has("gato_lixo_quebra")
    mod.aplicar_estado_save({})
    k39 = k39 and mod.quebra_atual() == ""
    mod.aplicar_estado_save(salvo["gato_lixo_quebra"])
    k39 = k39 and mod.quebra_atual() == "torneira" \
        and mod.nivel_lixo() == 64.0
    print("TESTE_ONDA3_K39_QUEBRA tempo_lampada_faztudo_",
        "save=", k39, " consertos=", mod._consertos,
        " ", "OK" if k39 else "FALHOU")
    # restaura p/ o resto da suite
    mod.aplicar_estado_save({})
    _limpar_dividas_teste()
    _gato.posicionar(Vector2(2.25, 3.05), 0.0,
        Vector2(3.40, 2.80))
    _gato.definir_ativo(false)
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _jogador.parar_animacao()


## ---------- checks onda 3 (C): K18/K24/K28/K33 ----------
func _testar_onda3_ritual_foto_roupa() -> void:
    var mod = _ritual_noite
    _limpar_dividas_teste()
    get_tree().paused = false
    _telefone.clear()
    _escolha.clear()
    _canal.clear()
    if _main._visita and _main._visita.ativo():
        _main._visita.cancelar()
    iniciar_campanha()
    _main._montar_layout_video()
    if _gato_lixo_quebra:
        # quebra do dia (K39) no banheiro sequestraria o
        # T do ritual/cesta: limpa p/ testar o ritual
        _gato_lixo_quebra.aplicar_estado_save({})
    # K24: sujo (K10) resolve no banho; dentes na pia
    _preparar_dia_teste(1125.0)  # 18:45
    var brinq = _main._fase_a.brinquedos_roupa()
    if brinq and brinq.has_method("sujar"):
        brinq.sujar("brincadeira", 0.8, true)
    filho_nec["higiene"] = 70.0
    _filho.ir_para_ponto(Vector2(6.05, 2.65),
        Vector2(6.05, 1.60))
    _filho.definir_ativo(false)
    _jogador.ir_para(Vector3(6.05, 0.05, -1.80),
        Vector3(6.05, 0.85, -2.65))
    var k24: bool = mod.filho_sujo() \
        and String(_acao_contextual().get("tipo", "")) \
            == "banho_filho"
    # Lista 7: banho dele virou passo a passo (tipo do
    # prompt segue banho_filho); dirige T passo a passo,
    # canal de gesto acelera no poll, ate concluir o K24
    for passo_banho in 16:
        if String(_acao_contextual().get("tipo", "")) \
                != "banho_filho":
            break
        await _main._apertar_tecla(KEY_T)
        if not _canal.is_empty():
            _canal["restante"] = 0.01
            _poll_interacoes(0.02)
    k24 = k24 and mod._banho_hoje \
        and not mod.filho_sujo() \
        and float(filho_nec["higiene"]) < 20.0
    _filho.ir_para_ponto(Vector2(6.45, 0.75),
        Vector2(6.10, 0.75))
    _filho.definir_ativo(false)
    _jogador.ir_para(Vector3(6.10, 0.05, -1.35),
        Vector3(6.10, 0.85, -0.75))
    k24 = k24 and String(_acao_contextual().get(
        "tipo", "")) == "dentes_filho"
    for passo_dentes in 16:
        if String(_acao_contextual().get("tipo", "")) \
                != "dentes_filho":
            break
        await _main._apertar_tecla(KEY_T)
        if not _canal.is_empty():
            _canal["restante"] = 0.01
            _poll_interacoes(0.02)
    k24 = k24 and mod._dentes_hoje
    if not k24:
        print("K24_DEBUG acao=", _acao_contextual(),
            " canal=", _canal, " banho=", mod._banho_hoje,
            " dentes=", mod._dentes_hoje, " sujo=",
            mod.filho_sujo(), " hora=", hora_min,
            " mae_pos=", _jogador.global_position,
            " filho_pos=", _filho.global_position,
            " tel=", _telefone, " escolha=", _escolha)
    print("TESTE_ONDA3_K24_BANHO_DENTES sujo_resolve_",
        "ritual=", k24, " ", "OK" if k24 else "FALHOU")
    # K18: historia na cama escolhendo o livro (Y troca),
    # preto chama o pesadelo, efeito no dia seguinte
    _preparar_dia_teste(1185.0)  # 19:45
    var cama: Vector3 = mod._pos_cama()
    _filho.ir_para_ponto(Vector2(cama.x - 0.55,
        -cama.z - 0.85), Vector2(cama.x - 1.4, -cama.z - 1.2))
    _filho.definir_ativo(false)
    _jogador.ir_para(cama + Vector3(-1.40, 0.05, 1.20),
        cama + Vector3(0.0, 0.75, 0.0))
    var acao_hist := _acao_contextual()
    var k18: bool = String(acao_hist.get("tipo", "")) \
        == "historia" \
        and String(acao_hist.get("rotulo", "")) \
            .contains("azul")
    await _main._apertar_tecla(KEY_Y)  # troca o livro
    k18 = k18 and mod._livro_indice == 1
    mod._livro_indice = 8  # preto (terror, gancho K19/K29)
    var delta_antes := _energia_amanha_delta
    filho_nec["atencao"] = 60.0
    await _main._apertar_tecla(KEY_T)
    k18 = k18 and String(_canal.get("tipo", "")) \
        == "historia"
    if not _canal.is_empty():
        _canal["restante"] = 0.01
        _poll_interacoes(0.02)
    k18 = k18 and mod._historia_hoje \
        and "preto" in mod._historico_livros \
        and livro_preto_hoje \
        and _energia_amanha_delta >= delta_antes + 3.9 \
        and float(filho_nec["atencao"]) <= 35.1 \
        and _filho_dorme_ate_min >= 9999.0
    # pular o ritual: custo leve amanha, sem punicao dura
    _preparar_dia_teste(1200.0)
    mod._banho_hoje = false
    mod._dentes_hoje = false
    mod._historia_hoje = false
    filho_nec["higiene"] = 70.0
    _fechar_dia(false)
    k18 = k18 and leitura_texto().contains(
        "Sem história hoje")
    proximo_dia()
    _preparar_dia_teste(400.0)
    k18 = k18 and float(filho_nec["atencao"]) >= 49.9 \
        and float(filho_nec["higiene"]) >= 49.9
    if not k18:
        print("K18_DEBUG acao=", _acao_contextual(),
            " canal=", _canal, " historia=",
            mod._historia_hoje, " livro=", mod._livro_indice,
            " hora=", hora_min, " mae_pos=",
            _jogador.global_position, " filho_pos=",
            _filho.global_position, " tel=", _telefone)
    print("TESTE_ONDA3_K18_HISTORIA livro_pesadelo_pular_",
        "leve=", k18, " historico=", mod._historico_livros,
        " ", "OK" if k18 else "FALHOU")
    # K28: X fotografa (reduzida), O abre/fecha o album,
    # save guarda e restaura; save velho recomeca zerado
    _preparar_dia_teste(600.0)
    _filho.ir_para_ponto(Vector2(3.10, 2.70),
        Vector2(2.20, 2.60))
    _filho.definir_ativo(false)
    _jogador.ir_para(Vector3(2.20, 0.05, -2.60),
        Vector3(3.10, 0.85, -2.70))
    var fotos_antes: int = mod.fotos_album()
    await _main._apertar_tecla(KEY_X)
    await get_tree().create_timer(0.6).timeout
    var k28: bool = mod.fotos_album() == fotos_antes + 1
    if k28:
        var foto: Dictionary = mod._album[-1]
        k28 = String(foto["legenda"]).contains("Dia") \
            and (foto["textura"] as Texture2D).get_width() \
                == 320
    await _main._apertar_tecla(KEY_O)
    k28 = k28 and mod.album_aberto()
    await _main._apertar_tecla(KEY_O)
    k28 = k28 and not mod.album_aberto()
    var salvo := estado_save()
    k28 = k28 and salvo.has("ritual_noite")
    mod.aplicar_estado_save({})
    k28 = k28 and mod.fotos_album() == 0
    mod.aplicar_estado_save(salvo["ritual_noite"])
    k28 = k28 and mod.fotos_album() == fotos_antes + 1
    print("TESTE_ONDA3_K28_FOTO_ALBUM captura_legenda_",
        "save=", k28, " fotos=", mod.fotos_album(), " ",
        "OK" if k28 else "FALHOU")
    # K33: troca pula variante suja, sem limpa nao troca,
    # lavar na cesta devolve as variantes
    if _gato_lixo_quebra:
        _gato_lixo_quebra.aplicar_estado_save({})
    _preparar_dia_teste(600.0)
    mod._sujas_mae = [1, 2]
    mod._sujas_filho = [0]
    _jogador.trocar_roupa(0)
    mod._sincronizar_roupas()
    _jogador.trocar_roupa(1)  # suja: pula pra 3
    mod._poll_roupas()
    var k33: bool = _jogador.roupa_indice() == 3 \
        and 0 in mod._sujas_mae \
        and mod.total_cesta() == 4
    mod._sujas_mae = [0, 1, 2, 4, 5]
    _jogador.trocar_roupa(4)  # so restam sujas: volta
    mod._poll_roupas()
    k33 = k33 and _jogador.roupa_indice() == 3
    _jogador.ir_para(Vector3(6.50, 0.05, -1.15),
        Vector3(7.02, 0.45, -1.50))
    k33 = k33 and String(_acao_contextual().get(
        "tipo", "")) == "lavar_roupa"
    await _main._apertar_tecla(KEY_T)
    if not _canal.is_empty():
        _canal["restante"] = 0.01
        _poll_interacoes(0.02)
    k33 = k33 and mod.total_cesta() == 0 \
        and mod._lavagens >= 1
    if not k33:
        print("K33_DEBUG acao=", _acao_contextual(),
            " canal=", _canal, " cesta=", mod.total_cesta(),
            " mae_pos=", _jogador.global_position,
            " filho_pos=", _filho.global_position,
            " roupa_mae=", _jogador.roupa_indice(),
            " sujas_mae=", mod._sujas_mae, " hora=", hora_min,
            " tel=", _telefone, " escolha=", _escolha,
            " colo=", _colo, " motivo=",
            _motivo_mae_ocupada_logica(), " sentado=",
            _main._sentado_em)
    print("TESTE_ONDA3_K33_CESTA pula_suja_acaba_lavar=",
        k33, " lavagens=", mod._lavagens, " ",
        "OK" if k33 else "FALHOU")
    # restaura p/ o resto da suite
    iniciar_campanha()
    _limpar_dividas_teste()
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    _jogador.parar_animacao()


## ---------- check colo: andar livre (Lukas 2026-12-28) ----------
## Regressao do "mae com filho no colo nao consegue andar
## livremente": a fisica do filho continuava rodando no colo
## (gravidade acumulando, afundando ate o vigia religar a
## capsula dele sobreposta a dela = mae travada), a ancora
## seguia o yaw da camera (strafe/tras tiravam ele do peito
## em 3a pessoa) e a vassoura selava a abertura do corredor.
## WASD real via action_press; injeta a velocity.y que ~16 s
## de colo acumulavam p/ nao gastar 16 s de suite.
func _testar_colo_andar() -> void:
    _comecar_dia(false)
    _main._deitada_em = ""
    _jogador.definir_deitada(false)
    # abertura na cama do check anterior desliga a capsula
    (_jogador.get_node("Colisao") as CollisionShape3D) \
        .disabled = false
    _jogador.definir_visao(true, true)
    _filho.definir_ativo(false)
    _gato.definir_ativo(false)
    var pos := Vector3(1.2, 0.05, -2.87)
    _jogador.ir_para(pos, pos + Vector3(2.0, 0.0, 0.0))
    _filho.global_position = pos + Vector3(0.4, 0.02, 0.0)
    for i in 5:
        await get_tree().physics_frame
    var ok: bool = _pegar_colo() and no_colo()
    _filho.velocity.y = -160.0
    for i in 30:
        await get_tree().physics_frame
    ok = ok and _filho.velocity.y == 0.0 \
        and (_filho.get_node("Colisao")
            as CollisionShape3D).disabled
    # frente 2 s: antes dist=0 (travada na capsula dele)
    # Integracao colo x camera (2026-12-28): o modelo dela
    # renderiza interpolado entre passos de fisica (ate
    # 2,7 cm atras do corpo); o filho no colo tem que
    # acompanhar o MODELO, senao o offset filho-modelo
    # oscila a cada frame desenhado. Mede a 45 fps (taxa
    # do notebook) o offset horizontal filho-modelo.
    var inicio: Vector3 = _jogador.global_position
    var fps_antes := Engine.max_fps
    Engine.max_fps = 45
    # amostra no fim da cadeia de _process (sonda
    # prioridade 1000: par filho/modelo como desenhado;
    # amostrar no process_frame/deferred pega a fisica ja
    # avancada e o modelo, filho do corpo, arrastado
    # junto -- artefato de 1,4 cm medido; frame_post_draw
    # nao dispara headless)
    var offsets := [99.0, 0.0]
    var frames_base := Engine.get_physics_frames()
    var amostrar := func() -> void:
        if Engine.get_physics_frames() - frames_base <= 30:
            return
        var off: Vector3 = _filho.global_position \
            - _jogador.modelo.global_position
        off.y = 0.0
        offsets[0] = minf(offsets[0], off.length())
        offsets[1] = maxf(offsets[1], off.length())
    var sonda := Node.new()
    var script_sonda := GDScript.new()
    script_sonda.source_code = "extends Node\n" \
        + "var alvo: Callable\n" \
        + "func _process(_delta: float) -> void:\n" \
        + "\tif alvo.is_valid():\n\t\talvo.call()\n"
    script_sonda.reload()
    sonda.set_script(script_sonda)
    sonda.process_priority = 1000
    sonda.set("alvo", amostrar)
    add_child(sonda)
    var frames_fisica := 0
    Input.action_press("mover_frente")
    while frames_fisica < 120:
        await get_tree().process_frame
        frames_fisica = Engine.get_physics_frames() \
            - frames_base
    Input.action_release("mover_frente")
    sonda.queue_free()
    Engine.max_fps = fps_antes
    var offset_min: float = offsets[0]
    var offset_max: float = offsets[1]
    var desloc: Vector3 = _jogador.global_position - inicio
    desloc.y = 0.0
    ok = ok and desloc.length() > 1.4 and no_colo()
    # filho acompanha o modelo desenhado: offset constante
    # = COLO_DISTANCIA, sem oscilacao colo x camera
    ok = ok and offset_max - offset_min < 0.005 \
        and absf(offset_max - PoseBracos.COLO_DISTANCIA) \
            < 0.01
    # strafe e tras em 3a: filho continua no peito do modelo
    for trecho in [["mover_direita",
            Vector3(1.6, 0.05, -3.3)],
            ["mover_tras", Vector3(3.2, 0.05, -3.3)]]:
        var p: Vector3 = trecho[1]
        _jogador.velocity = Vector3.ZERO
        _jogador.ir_para(p, p + Vector3(2.0, 0.0, 0.0))
        for i in 5:
            await get_tree().physics_frame
        Input.action_press(trecho[0])
        for i in 72:
            await get_tree().physics_frame
        Input.action_release(trecho[0])
        var frente := _frente_corpo_mae()
        var offset: Vector3 = _filho.global_position \
            - _jogador.global_position
        offset.y = 0.0
        ok = ok and offset.normalized().dot(frente) > 0.9 \
            and absf(_filho.global_position.y
                - _jogador.global_position.y
                - PoseBracos.COLO_ALTURA) < 0.05 and no_colo()
    # rota sala -> abertura -> corredor -> porta do quarto
    _jogador.velocity = Vector3.ZERO
    _jogador.ir_para(Vector3(3.0, 0.05, -3.3),
        Vector3(5.0, 0.05, -3.3))
    for i in 5:
        await get_tree().physics_frame
    for destino in [Vector3(3.9, 0.05, -3.12),
            Vector3(5.0, 0.05, -3.15),
            Vector3(5.0, 0.05, -4.3)]:
        # sem curto-circuito: a rota roda mesmo se um elo
        # anterior ja falhou (diagnostico completo)
        var perna_ok: bool = await _perna_colo(destino)
        ok = ok and perna_ok
    if not _main._portas["quarto_principal"]["aberta"]:
        _main._alternar_porta("quarto_principal")
        for i in 45:
            await get_tree().physics_frame
    var perna_final: bool = await _perna_colo(
        Vector3(6.5, 0.05, -4.3))
    ok = ok and perna_final
    ok = ok and no_colo() and _filho.velocity.y == 0.0 \
        and (_filho.get_node("Colisao")
            as CollisionShape3D).disabled
    print("TESTE_COLO_ANDAR colo_longo_strafe_tras_rota=",
        ok, " mae=", _jogador.global_position,
        " filho=", _filho.global_position,
        " offset_modelo_min=", snappedf(offset_min, 0.001),
        " offset_modelo_max=", snappedf(offset_max, 0.001),
        " ", "OK" if ok else "FALHOU")
    # restaura p/ o resto da suite
    _soltar_colo(false)
    if _main._portas["quarto_principal"]["aberta"]:
        _main._alternar_porta("quarto_principal")
    _filho.ir_para_ponto(Vector2(3.40, 2.80),
        Vector2(2.30, 2.85))
    _filho.definir_ativo(false)
    _jogador.definir_visao(false, true)


## Perna da rota do check do colo: W real com yaw virando
## p/ o destino (mouse simulado), teto de 8 s por perna.
func _perna_colo(destino: Vector3) -> bool:
    Input.action_press("mover_frente")
    var chegou := false
    for i in 480:
        var d: Vector3 = destino - _jogador.global_position
        d.y = 0.0
        if d.length() < 0.18:
            chegou = true
            break
        var yaw := atan2(-d.x, -d.z)
        _jogador.set("_yaw", yaw)
        _jogador.rotation.y = yaw
        await get_tree().physics_frame
    Input.action_release("mover_frente")
    return chegou


## K17: janela/sonolento, pausa de demanda, desfecho calmo,
## birra+bagunca, acolher acalma, save/load/migracao. Sem o
## Agente B (iniciar_soneca_tarde), o fallback ir_dormir
## mantem a suite verde -- o print diz qual caminho rodou.
func _testar_k17_soneca_atencao() -> void:
    var tem_b: bool = _filho.has_method(
        "iniciar_soneca_tarde")
    iniciar_campanha()
    _preparar_dia_teste(750.0)  # 12:30
    mae["energia"] = 90.0
    mae["estresse"] = 10.0
    for k in filho_nec:
        filho_nec[k] = 20.0
    filho_nec["atencao"] = 30.0
    filho_nec["sono"] = 50.0
    _main._portas["quarto_principal"]["aberta"] = true
    (_main._portas["quarto_principal"]["pivo"] as Node3D) \
        .rotation.y = float(
            _main._portas["quarto_principal"]["aberto"])
    registrar_atencao_filho(15.0, "objeto")
    registrar_atencao_filho(12.0, "elogio")
    registrar_atencao_filho(18.0, "colo")
    avancar_minutos_jogo(35.0)  # 13:05 sonolento
    var ok: bool = _sonolento_tarde() \
        and _filho.expressao_atual() == &"sonolento" \
        and not _soneca_ativa
    # B exige filho ativo p/ iniciar; sem awaits no meio,
    # ativar so no cruzamento nao deixa a ronda andar
    _filho.sair_da_espera()  # colo_andar pode deixar esperando
    # filho inativo nao completa o "levantando" do sono da
    # noite; no jogo ativo ele completa sozinho
    _filho._dormir_fase = ""
    _filho.definir_ativo(true)
    avancar_minutos_jogo(30.0)  # 13:35 soneca comecou
    _filho.definir_ativo(false)
    ok = ok and _soneca_ativa and not _soneca_feita_hoje
    # demanda pausa e urgencia congela durante a soneca
    filho_nec["atencao"] = 90.0
    var sono_antes := float(filho_nec["sono"])
    var fome_antes := float(filho_nec["fome"])
    avancar_minutos_jogo(30.0)
    ok = ok and degrau_demanda_filho() == 0 \
        and absf(float(filho_nec["atencao"]) - 90.0) < 0.01 \
        and float(filho_nec["sono"]) < sono_antes - 10.0 \
        and float(filho_nec["fome"]) - fome_antes < 1.0 \
        and _atencao_divida_dia < 1.0
    var dividas_antes := dividas.size()
    avancar_minutos_jogo(60.0)  # passa do ate (75 min)
    ok = ok and not _soneca_ativa and _soneca_feita_hoje \
        and _soneca_desfecho == "calmo" \
        and float(filho_nec["atencao"]) <= 55.0 \
        and dividas.size() == dividas_antes
    # birra: manha sem atencao (urgencia alta sustentada)
    _limpar_dividas_teste()
    if _main._casa and _main._casa.has_method(
            "limpar_sujeiras"):
        _main._casa.limpar_sujeiras()
    _comecar_dia(false)
    _preparar_dia_teste(700.0)
    mae["energia"] = 90.0
    mae["estresse"] = 10.0
    for k in filho_nec:
        filho_nec[k] = 20.0
    filho_nec["atencao"] = 95.0
    filho_nec["sono"] = 60.0
    _filho.sair_da_espera()
    _filho._dormir_fase = ""
    _filho.definir_ativo(true)
    avancar_minutos_jogo(115.0)  # 13:35, divida acumulou
    _filho.definir_ativo(false)
    var birra: bool = _soneca_ativa \
        and _atencao_divida_dia > 25.0 \
        and saldo_atencao_dia() < 0.0
    avancar_minutos_jogo(80.0)  # acorda manhoso e bagunca
    birra = birra and _soneca_desfecho == "birra" \
        and float(filho_nec["atencao"]) >= 70.0 \
        and dividas.size() >= 1
    # interacao minima no entorno do acordar acalma
    var atencao_birra := float(filho_nec["atencao"])
    registrar_atencao_filho(12.0, "elogio")
    birra = birra and _soneca_birra_ate_min < 0.0 \
        and float(filho_nec["atencao"]) \
            < atencao_birra - 15.0
    # save/load + migracao de save antigo sem a chave
    var salvo := estado_save()
    var save_ok: bool = salvo.has("soneca_tarde") \
        and bool(salvo["soneca_tarde"]["feita"]) \
        and float(salvo["soneca_tarde"]["atencao_divida"]) \
            > 25.0
    aplicar_estado_save(salvo)
    save_ok = save_ok and _soneca_feita_hoje \
        and _soneca_desfecho == "birra" \
        and _atencao_divida_dia > 25.0
    var antigo := estado_save()
    antigo.erase("soneca_tarde")
    aplicar_estado_save(antigo)
    save_ok = save_ok and not _soneca_feita_hoje \
        and not _soneca_ativa \
        and _atencao_divida_dia == 0.0
    if _main._casa and _main._casa.has_method(
            "limpar_sujeiras"):
        _main._casa.limpar_sujeiras()
    _filho.definir_ativo(false)
    print("TESTE_K17_SONECA_ATENCAO janela_pausa_calmo_",
        "birra_bagunca_save=", ok and birra and save_ok,
        " calmo=", ok, " birra=", birra, " save=", save_ok,
        " metodo_b=", tem_b, " ",
        "OK" if ok and birra and save_ok else "FALHOU")


## K19: armario de livros por cor — checks do modulo
## (catalogo/orcamento, pegar/guardar, historia com o
## livro da mao, cabeceira, influencia placeholder,
## save/migracao), restaurando o estado da suite.
func _testar_k19_livros_armario() -> void:
    if not _livros:
        print("TESTE_K19_LIVROS_ARMARIO modulo_ausente=",
            false, " FALHOU")
        return
    var checks: Dictionary = _livros.testar()
    var ok := true
    for chave in checks:
        ok = ok and bool(checks[chave])
    print("TESTE_K19_LIVROS_ARMARIO pegar_guardar_",
        "historia_cabeceira_influencia_save=", ok,
        " checks=", JSON.stringify(checks), " ",
        "OK" if ok else "FALHOU")
