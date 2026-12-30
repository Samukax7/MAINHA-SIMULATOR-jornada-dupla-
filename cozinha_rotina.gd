extends Node3D
## Fase C da lista aprovada pelo Lukas (2026-12-26): rotina
## completa de cozinhar, passo a passo, sem teleporte nem
## duplicacao. A sequencia dele:
##   C1 comida da geladeira -> bancada (e pode devolver)
##   C2 panela do armario -> bancada (e pode devolver)
##   C3 comida dentro da panela (F mirando a panela tira de
##      volta antes de cozinhar -- regra registrada)
##   C4 fogao/forno/micro-ondas conforme a comida (cada comida
##      declara destino; destino errado recusa com aviso;
##      micro-ondas NAO aceita panela de metal -- regra simples:
##      comida de micro vai no pote, direto)
##   C5 esperar: crua -> pronta (vapor + som) -> passada do
##      ponto se esquecer; mae livre enquanto espera. Tempo
##      real curto de placeholder (TEMPOS abaixo, numero de
##      ajuste; relogio do dia e Fase D)
##   C6 pratos/talheres/copos do armario -> mesa (lugares da
##      mae e do filho), durante o cozimento sem interromper
##   C7 racao do pote -> tigela; gato vem comer (ou registra a
##      intencao sem travar a ronda); tigela esvazia depois
##   C8 servir da panela/pote nos pratos (2 porcoes; panela
##      esvazia e fica suja; servir passada do ponto pode e
##      fica registrado no prato)
##   C9 mae e filho comem sentados (levantar no meio nao
##      quebra: progresso fica), pratos sujos empilham na pia
##
## Os itens sao os placeholders da Fase A adotados (mesmo no,
## sem copia): 20 comidas da geladeira/freezer, panela_guardada,
## 2 pratos da pilha, 2 copos e 2 xicaras do armario alto
## (cafe vai na xicara; copo e agua/suco -- correcao do Lukas
## 2026-12-28); talheres da mae/
## filho sao instancias novas do talheres.glb na prateleira.
## O conjunto em uso da mesa/fogao continua onde estava.
## O main.gd liga mira, prompt e input (E/F/R/Q/clique) aqui,
## no mesmo molde da cozinha_interativa.gd (fantasma verde/
## vermelho, animacao de pegar pelos sinais).
##
## K45 (maos + receitas): gesto one-shot sobre o IK existente
## (pose_bracos despejar/servir/mexer via player.gesto_cozinha)
## nas operacoes que ja existiam, e receita como sequencia
## curta derivada dos ingredientes na panela (RECEITAS abaixo)
## -- sem mao flutuante, tela/HUD, moeda ou minigame. Seguir
## receita e cozinhar livre coexistem: conjunto sem receita
## vira "mistura da casa" e come igual (falha suave).

signal aviso(texto: String)
signal item_pego(id: String)
signal item_colocado(id: String, local: String)
signal cozimento_mudou(id: String, estado: String)
signal serviu(prato_id: String, estado: String)
signal comeu(quem: String)
signal gato_comeu
signal cafe_bebido(id: String)
## Suco bebido de verdade ("mae" na mao / "filho" sentado
## com o copo dele na mesa): quem paga sede/fome e a logica,
## igual ao comeu -- servir nao paga nada.
signal suco_bebido(quem: String)

const DIR_COZINHA := "res://assets/cozinha_interativa/"
## Tempos de placeholder em segundos reais: [pronta,
## passada depois da pronta]. Numero de ajuste p/ playtest;
## com o relogio do dia (Fase D) vira tempo de jogo.
const TEMPOS := {
    "fogao": [25.0, 20.0],
    "forno": [35.0, 25.0],
    "microondas": [12.0, 10.0],
}
## Ajuste 4: cafe no micro fica pronto sozinho em tempo
## curto (comida de micro segue TEMPOS); porta aberta pausa,
## pronto esquecido nao passa do ponto nem vira divida.
const TEMPO_CAFE_MICRO := 8.0
const TEMPO_COMER_MAE := 8.0
const TEMPO_COMER_FILHO := 10.0
const TEMPO_GATO_COMER := 6.0
const CADEIRA_MAE := "cadeira_jantar_1"
const CADEIRA_FILHO := "cadeira_jantar_2"
## Destino declarado de cada comida da geladeira (C4).
## "nenhum" = nao cozinha nesta rotina (come/bebe direto);
## a panela recusa com aviso, sem meio-termo bugado.
const DESTINOS := {
    "proteina": "fogao", "legume": "fogao", "ovo": "fogao",
    "legume_congelado": "fogao", "verdura_gaveta": "fogao",
    "manteiga": "fogao", "molho": "fogao",
    "tempero_porta": "fogao",
    "queijo": "forno", "proteina_congelada": "forno",
    "sobra": "microondas", "sobra_congelada": "microondas",
    "leite": "nenhum", "leite_porta": "nenhum",
    "suco": "nenhum", "iogurte": "nenhum", "garrafa": "nenhum",
    "garrafa_agua": "nenhum", "fruta": "nenhum",
    "sorvete": "nenhum",
    # Lista 6 C3: despensa fisica na bancada do canto
    # (pacotes pegaveis, mesmo modelo de porcoes da
    # geladeira; mercado repoe pelo catalogo K6). Arroz/
    # feijao/pao ja existiam no ledger do mercado e ganham
    # item de verdade aqui; os 4 novos sao farinha de
    # trigo, farinha de mandioca, chocolate em po e
    # fermento. Destino e o caminho principal do pacote;
    # receita de outro utensilio aceita pelo conjunto
    # (ver _motivo_colocar_no_recipiente).
    "arroz": "fogao", "feijao": "fogao",
    "farinha_mandioca": "fogao",
    "pao_frances": "forno", "farinha_trigo": "forno",
    "chocolate_po": "forno", "fermento": "forno",
}
## Ids canonicos das receitas C3: o item fisico pode ser a
## variante da geladeira (congelado/porta/gaveta) e o
## acucar/cafe entram virtuais (colher do pote/caixa, o
## pacote nao some na panela). receita_de normaliza.
const ALIAS_INGREDIENTE := {
    "leite_porta": "leite", "legume_congelado": "legume",
    "proteina_congelada": "proteina",
    "sobra_congelada": "sobra", "verdura_gaveta": "verdura",
    "pote_acucar": "acucar", "caixa_cafe": "cafe",
}
## Rotulo de ingrediente sem item proprio (virtual/alias)
## p/ prompt, dica e livro.
const ROTULO_INGREDIENTE := {
    "acucar": "açúcar", "cafe": "café", "verdura": "verdura",
    "leite": "leite", "legume": "legumes",
    "proteina": "proteína", "sobra": "sobra",
    "ovo": "ovos", "queijo": "queijo", "fruta": "frutas",
    "iogurte": "iogurte", "sorvete": "sorvete",
    "arroz": "arroz", "feijao": "feijão",
    "pao_frances": "pão francês",
    "farinha_trigo": "farinha de trigo",
    "farinha_mandioca": "farinha de mandioca",
    "chocolate_po": "chocolate em pó",
    "fermento": "fermento", "manteiga": "manteiga",
    "molho": "molho", "tempero_porta": "temperos",
    "suco": "suco",
}
const NOME_DESTINO := {
    "fogao": "fogão", "forno": "forno",
    "microondas": "micro-ondas", "nenhum": "sem cozinhar",
}
## K45 + Lista 6 C3: receitas como nome + leitura sobre o
## gesto que ja existe (panela/forma/tigela/forno/micro),
## sem moeda, HUD nem minigame novo. As 42 de C3.1-C3.14
## (3 por combinacao, na ordem da lista; as 4 do K45 sao
## as canonicas dos grupos delas). Receita casa quando os
## ingredientes pedidos estao no recipiente (ordem livre,
## subset: extra de tempero/manteiga/molho/verdura/acucar/
## fermento nao quebra); a de mais ingredientes vence, e
## no empate a primeira da lista (canonica do grupo).
## Contexto opcional de receita_de (utensilio/destino/
## variante) desempata o mesmo conjunto em utensilios
## diferentes (frittata na forma x rabanada na panela).
## Sem receita = "mistura da casa", cozinha e come igual
## (falha suave, sem nota). Bolo sem fermento vira bolo
## solado e come igual (fermento e extra, nao trava).
## "gated" = receita do livro sem caminho jogavel ainda
## (variante sem escolha, xicara de bebida quente, servir
## no copo, oleo/vinagre inacessivel): nomeada no livro e
## em receita_de com contexto, mas o prompt da cozinha nao
## promete o que nao da pra fazer. Omelete e a preferida
## do filho (atencao K17 1x/dia); a panelada ganha nome
## de domingo no domingo do K8.
const RECEITAS := [
    # C3.1 arroz + feijao + ovo (panela/fogao)
    {"id": "prato_feito", "grupo": "C3.1",
        "nome": "arroz, feijão e ovo frito",
        "ingredientes": ["arroz", "feijao", "ovo"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "o prato feito de casa"},
    {"id": "mexido_mineiro", "grupo": "C3.1",
        "nome": "mexido mineiro",
        "ingredientes": ["arroz", "feijao", "ovo"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "variante": "mineiro",
        "gated": "variante do prato feito, sem escolha de modo ainda",
        "nota": "arroz e feijão da sobra mexidos com ovo"},
    {"id": "arroz_frigideira_ovo_feijao", "grupo": "C3.1",
        "nome": "arroz de frigideira com ovo e feijão",
        "ingredientes": ["arroz", "feijao", "ovo"],
        "extras": ["verdura"],
        "utensilio": "panela", "destino": "fogao",
        "variante": "frigideira",
        "gated": "variante do prato feito, sem escolha de modo ainda",
        "nota": "feijão por cima do arroz com ovo"},
    # C3.2 ovo + legume (panela; queijo de extra)
    {"id": "omelete", "grupo": "C3.2",
        "nome": "omelete de legumes",
        "ingredientes": ["ovo", "legume"],
        "extras": ["queijo", "verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "preferida": true, "nota": "a preferida dele"},
    {"id": "omelete_recheada", "grupo": "C3.2",
        "nome": "omelete recheada de queijo e legume",
        "ingredientes": ["ovo", "legume", "queijo"],
        "extras": ["verdura"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "queijo derretendo por dentro"},
    {"id": "ovos_mexidos_verdura", "grupo": "C3.2",
        "nome": "ovos mexidos com verdura",
        "ingredientes": ["ovo", "verdura"],
        "extras": ["queijo", "manteiga"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "tomate e cebola da gaveta"},
    # C3.3 proteina + legume (panela)
    {"id": "refogado", "grupo": "C3.3",
        "nome": "refogado de proteína com legumes",
        "ingredientes": ["proteina", "legume"],
        "extras": ["verdura", "tempero_porta", "molho"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "o refogado de todo dia"},
    {"id": "proteina_panela_molho", "grupo": "C3.3",
        "nome": "proteína de panela com legume e molho",
        "ingredientes": ["proteina", "legume", "molho"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "molho apurando na panela"},
    {"id": "sopa_legumes_proteina", "grupo": "C3.3",
        "nome": "sopa de legumes com proteína",
        "ingredientes": ["proteina", "legume"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "variante": "sopa",
        "gated": "variante com água, sem escolha de modo ainda",
        "nota": "água da pia e tigela pra servir"},
    # C3.4 proteina + ovo (panela; arroz de extra)
    {"id": "mexido_proteina", "grupo": "C3.4",
        "nome": "mexido de proteína com ovos",
        "ingredientes": ["proteina", "ovo"],
        "extras": ["arroz", "verdura"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "mexido rápido da noite"},
    {"id": "panelada_domingo", "grupo": "C3.4",
        "nome": "mexido completo da mainha",
        "nome_domingo": "panelada de domingo da mainha",
        "ingredientes": ["proteina", "legume", "ovo"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "domingo": true, "nota": "janta diferente de domingo"},
    {"id": "arroz_proteina_ovo", "grupo": "C3.4",
        "nome": "arroz com proteína e ovo mexido",
        "ingredientes": ["arroz", "proteina", "ovo"],
        "extras": ["verdura", "legume"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "tudo junto numa panela só"},
    # C3.5 pao frances + ovo + queijo (forma/forno, chapa)
    {"id": "pao_ovo_queijo_assado", "grupo": "C3.5",
        "nome": "pão com ovo e queijo assado",
        "ingredientes": ["pao_frances", "ovo", "queijo"],
        "extras": ["manteiga"],
        "utensilio": "forma", "destino": "forno",
        "nota": "ninho no miolo do pão"},
    {"id": "pao_ovo_chapa_queijo", "grupo": "C3.5",
        "nome": "pão de ovo na chapa com queijo",
        "ingredientes": ["pao_frances", "ovo", "queijo"],
        "extras": ["manteiga"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "queijo derretido na chapa"},
    {"id": "frittata_pao", "grupo": "C3.5",
        "nome": "frittata de pão amanhecido",
        "ingredientes": ["pao_frances", "ovo", "leite",
            "queijo"],
        "extras": ["verdura"],
        "utensilio": "forma", "destino": "forno",
        "nota": "pão de ontem vira janta"},
    # C3.6 pao + queijo + manteiga (forno/micro, chapa)
    {"id": "queijo_quente", "grupo": "C3.6",
        "nome": "queijo quente",
        "ingredientes": ["pao_frances", "queijo", "manteiga"],
        "extras": [],
        "utensilio": "forma", "destino": "forno",
        "nota": "clássico do lanche"},
    {"id": "pao_chapa_manteiga_queijo", "grupo": "C3.6",
        "nome": "pão na chapa com manteiga e queijo",
        "ingredientes": ["pao_frances", "manteiga"],
        "extras": ["queijo"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "casquinha dourada na chapa"},
    {"id": "rabanada_salgada_queijo", "grupo": "C3.6",
        "nome": "rabanada salgada de queijo",
        "ingredientes": ["pao_frances", "leite", "ovo",
            "queijo"],
        "extras": ["manteiga"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "molha no leite com ovo e doura"},
    # C3.7 leite + fruta + iogurte (tigela, sem fogo)
    {"id": "vitamina_fruta", "grupo": "C3.7",
        "nome": "vitamina de fruta com leite",
        "ingredientes": ["fruta", "leite"],
        "extras": ["acucar", "iogurte"],
        "utensilio": "tigela", "destino": "nenhum",
        "gated": "monta na tigela, servir no copo ainda não",
        "nota": "fruta amassada com leite"},
    {"id": "smoothie_fruta_iogurte", "grupo": "C3.7",
        "nome": "smoothie cremoso de fruta e iogurte",
        "ingredientes": ["fruta", "iogurte", "leite"],
        "extras": ["acucar"],
        "utensilio": "tigela", "destino": "nenhum",
        "gated": "monta na tigela, servir no copo ainda não",
        "nota": "cremoso, sem liquidificador"},
    {"id": "salada_fruta_iogurte", "grupo": "C3.7",
        "nome": "salada de fruta com iogurte",
        "ingredientes": ["fruta", "iogurte"],
        "extras": ["acucar"],
        "utensilio": "tigela", "destino": "nenhum",
        "nota": "iogurte por cima da fruta picada"},
    # C3.8 arroz + queijo + legume (forma/forno)
    {"id": "arroz_forno_gratinado", "grupo": "C3.8",
        "nome": "arroz de forno gratinado com legumes",
        "ingredientes": ["arroz", "queijo", "legume"],
        "extras": ["leite", "verdura"],
        "utensilio": "forma", "destino": "forno",
        "nota": "queijo dourando por cima"},
    {"id": "arroz_forno_cremoso_sobra", "grupo": "C3.8",
        "nome": "arroz de forno cremoso de sobra",
        "ingredientes": ["sobra", "queijo", "leite"],
        "extras": ["legume"],
        "utensilio": "forma", "destino": "forno",
        "nota": "sobra de ontem, cara nova"},
    {"id": "arroz_grega_forno", "grupo": "C3.8",
        "nome": "arroz à grega de forno",
        "ingredientes": ["arroz", "legume", "verdura"],
        "extras": ["queijo"],
        "utensilio": "forma", "destino": "forno",
        "nota": "legume colorido, queijo por cima"},
    # C3.9 feijao + legume/proteina (panela)
    {"id": "sopa_feijao_legumes", "grupo": "C3.9",
        "nome": "sopa de feijão com legumes",
        "ingredientes": ["feijao", "legume"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "caldo grosso de feijão"},
    {"id": "feijao_tropeiro", "grupo": "C3.9",
        "nome": "feijão tropeiro simples",
        "ingredientes": ["feijao", "ovo",
            "farinha_mandioca"],
        "extras": ["verdura", "proteina"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "farinha de mandioca soltinha"},
    {"id": "caldo_feijao_proteina", "grupo": "C3.9",
        "nome": "caldo de feijão com proteína e verdura",
        "ingredientes": ["feijao", "proteina", "verdura"],
        "extras": ["tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "pra comer de colher"},
    # C3.10 farinha de trigo + ovo + leite + acucar
    # (forma/forno; fermento de extra, sem ele sola)
    {"id": "bolo_simples", "grupo": "C3.10",
        "nome": "bolo simples da mainha",
        "ingredientes": ["farinha_trigo", "ovo", "leite",
            "acucar"],
        "extras": ["fermento", "manteiga"],
        "utensilio": "forma", "destino": "forno",
        "nota": "sem fermento vira bolo solado"},
    {"id": "bolo_chocolate", "grupo": "C3.10",
        "nome": "bolo de chocolate",
        "ingredientes": ["farinha_trigo", "ovo", "leite",
            "acucar", "chocolate_po"],
        "extras": ["fermento", "manteiga"],
        "utensilio": "forma", "destino": "forno",
        "nota": "chocolate em pó na massa"},
    {"id": "panqueca_doce", "grupo": "C3.10",
        "nome": "panqueca doce de panela",
        "ingredientes": ["farinha_trigo", "ovo", "leite"],
        "extras": ["acucar", "fermento", "chocolate_po"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "sem forma, direto na panela"},
    # C3.11 leite + cafe/chocolate (xicara/micro)
    {"id": "cafe_com_leite", "grupo": "C3.11",
        "nome": "café com leite",
        "ingredientes": ["leite", "cafe"],
        "extras": ["acucar"],
        "utensilio": "xicara", "destino": "microondas",
        "gated": "xícara de bebida quente ainda não",
        "nota": "o café dela, com leite"},
    {"id": "chocolate_quente", "grupo": "C3.11",
        "nome": "chocolate quente",
        "ingredientes": ["leite", "chocolate_po", "acucar"],
        "extras": [],
        "utensilio": "xicara", "destino": "microondas",
        "gated": "xícara de bebida quente ainda não",
        "nota": "casa com o alívio do chocolate"},
    {"id": "leite_quente_acucar", "grupo": "C3.11",
        "nome": "leite quente com açúcar",
        "ingredientes": ["leite", "acucar"],
        "extras": [],
        "utensilio": "xicara", "destino": "microondas",
        "gated": "xícara de bebida quente ainda não",
        "nota": "o da noite difícil"},
    # C3.12 sobra + queijo/legume (forma/panela)
    {"id": "sobra_gratinada_queijo", "grupo": "C3.12",
        "nome": "sobra gratinada com queijo",
        "ingredientes": ["sobra", "queijo"],
        "extras": ["leite"],
        "utensilio": "forma", "destino": "forno",
        "nota": "gratina e parece prato novo"},
    {"id": "mexido_sobra_ovo", "grupo": "C3.12",
        "nome": "mexido de sobra com ovo",
        "ingredientes": ["sobra", "ovo"],
        "extras": ["verdura", "queijo"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "sobra mexida com ovo na panela"},
    {"id": "sopa_sobra_legume", "grupo": "C3.12",
        "nome": "sopa de sobra com legume",
        "ingredientes": ["sobra", "legume"],
        "extras": ["verdura", "tempero_porta"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "nada se perde"},
    # C3.13 fruta + sorvete/iogurte + acucar (tigela)
    {"id": "fruta_sorvete", "grupo": "C3.13",
        "nome": "fruta com sorvete",
        "ingredientes": ["fruta", "sorvete"],
        "extras": ["acucar"],
        "utensilio": "tigela", "destino": "nenhum",
        "nota": "sobremesa de domingo"},
    {"id": "creme_fruta_iogurte", "grupo": "C3.13",
        "nome": "creme de fruta com iogurte",
        "ingredientes": ["fruta", "iogurte", "acucar"],
        "extras": [],
        "utensilio": "tigela", "destino": "nenhum",
        "nota": "fruta amassada no iogurte adoçado"},
    {"id": "vitamina_grossa_sorvete", "grupo": "C3.13",
        "nome": "vitamina grossa tipo sorvete",
        "ingredientes": ["fruta", "sorvete", "leite"],
        "extras": ["acucar"],
        "utensilio": "tigela", "destino": "nenhum",
        "gated": "monta na tigela, servir no copo ainda não",
        "nota": "grossa, de colher"},
    # C3.14 legume + verdura + molho (panela/tigela/forma)
    {"id": "refogado_legumes_verdura", "grupo": "C3.14",
        "nome": "refogado de legumes com verdura",
        "ingredientes": ["legume", "verdura"],
        "extras": ["tempero_porta", "molho"],
        "utensilio": "panela", "destino": "fogao",
        "nota": "só legume, bem temperado"},
    {"id": "salada_morna_vinagrete", "grupo": "C3.14",
        "nome": "salada morna de legume com vinagrete",
        "ingredientes": ["legume", "verdura"],
        "extras": [],
        "utensilio": "tigela", "destino": "nenhum",
        "gated": "óleo e vinagre ainda inacessíveis",
        "nota": "vinagrete por cima do legume morno"},
    {"id": "legume_molho_queijo_forno", "grupo": "C3.14",
        "nome": "legume ao molho com queijo por cima",
        "ingredientes": ["legume", "verdura", "molho",
            "queijo"],
        "extras": ["tempero_porta"],
        "utensilio": "forma", "destino": "forno",
        "nota": "gratina no forno"},
]
const RECEITA_PREFERIDA := "omelete"
## Pontos de atencao K17 da preferida (mesma escala do
## elogio/objeto da logica; 1x/dia, anti-farm no _preferida_dia)
const ATENCAO_PREFERIDA := 12.0
## Lugares na mesa (local da peca mesa_jantar, tampo a 0,79):
## lado sul, o das cadeiras; mae a oeste, filho a leste.
## Prato pousa sobre o conjunto em uso que ja estava posto.
const LUGARES := {
    "prato_mae": Vector3(-0.38, 0.816, 0.24),
    "prato_filho": Vector3(0.38, 0.816, 0.24),
    "talher_mae": Vector3(-0.60, 0.795, 0.24),
    "talher_filho": Vector3(0.60, 0.795, 0.24),
    "copo_mae": Vector3(-0.38, 0.79, 0.00),
    "copo_filho": Vector3(0.38, 0.79, 0.00),
}
const BOCAS := [Vector3(0.90, 0.90, -5.41),
    Vector3(1.20, 0.90, -5.41), Vector3(0.90, 0.90, -5.70),
    Vector3(1.20, 0.90, -5.70)]
const GRADE_FORNO := Vector3(1.05, 0.425, -5.58)
const PORTA_FORNO := "fogao_forno:Pivo_Porta_Forno"
const PORTA_MICRO := "microondas:Pivo_Porta_Microondas"
const PORTA_GELADEIRA := "geladeira:Pivo_Porta_Geladeira"
const PORTA_FREEZER := "geladeira:Pivo_Porta_Freezer"
const PORTAS_BAIXO := ["armario_baixo:Pivo_Porta_Esquerda",
    "armario_baixo:Pivo_Porta_Direita"]
const PORTAS_ALTO := ["armario_alto:Pivo_Porta_Esquerda",
    "armario_alto:Pivo_Porta_Direita"]
## Ajuste 2: centro x (mundo) dos modulos de duas folhas,
## p/ acessibilidade por lado -- item atras da folha
## fechada nao e miravel pela vizinha aberta (antes
## _alguma_aberta liberava os dois lados). Centros de
## cozinha_interativa.gd:MODULOS.
const CENTRO_X_BAIXO := 3.25
const CENTRO_X_ALTO := 3.35
## Ajuste pre-Lista4 (Lukas): comida passada do ponto pode
## ser jogada fora na lixeira da cozinha (mesma ancora do
## gato_lixo_quebra.gd POS_LIXEIRA). Nao existe estado
## "estragada" separado: passada e o estado descartavel.
const POS_LIXEIRA_COZINHA := Vector3(0.42, 0.55, -5.03)

var _main
var _jogador: CharacterBody3D
var _camera: Camera3D
var _itens := {}       # id -> {...}
var _carregando := ""
var _estado_inicial := {}  # snapshot do setup p/ reset de teste
var _yaw_item := 0.0
var _fantasma_valido := false
var _fantasma_local := ""
var _fantasma_motivo := ""
var _fantasma_pos := Vector3.ZERO
var _ultimo_motivo := ""
var _tempo := 0.0
var _som_cozinhando := false
var _som_micro := false  # loop microondas_funcionando ligado?
var _filho_rechamar := 0.0
var _mae_comendo := false
var _preferida_dia := 0  # K45: dia da ultima atencao da preferida
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _mat_destaque: StandardMaterial3D
var _mats := {}
var _boca_glow: MeshInstance3D
var _forno_glow: MeshInstance3D
var _micro_glow: MeshInstance3D


func setup(main, jogador: CharacterBody3D,
        camera: Camera3D) -> void:
    _main = main
    _jogador = jogador
    _camera = camera
    _mat_ok = _material_brilho(Color(0.3, 1.0, 0.45, 0.45),
        Color(0.15, 0.8, 0.3))
    _mat_ruim = _material_brilho(Color(1.0, 0.3, 0.3, 0.45),
        Color(0.85, 0.15, 0.15))
    _mat_destaque = _material_brilho(Color(0.35, 0.9, 1.0, 0.28),
        Color(0.2, 0.75, 0.9))
    _adotar_comidas()
    _adotar_panela()
    _adotar_recipientes_c3()
    _adotar_louca()
    _criar_cafe_bancada()
    _criar_despensa_c3()
    _criar_racao_e_gato()
    _criar_brilhos()
    # Fase C: a tigela nasce vazia esperando a racao (C7);
    # na Fase A ela nascia cheia so p/ mostrar o estado
    _main._fase_a.definir_tigela_gato(false)
    if _main._gato and _main._gato.has_signal("comeu"):
        _main._gato.comeu.connect(_ao_gato_comeu)
    if _main._gato and _main._gato.has_signal("desistiu_comer"):
        _main._gato.desistiu_comer.connect(_ao_gato_desistiu)
    _estado_inicial = estado_save()


func _material_brilho(cor: Color, emissao: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = cor
    m.emission_enabled = true
    m.emission = emissao
    m.emission_energy_multiplier = 0.7
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m


func _mat(nome: String, cor: Color) -> Material:
    if _mats.has(nome):
        return _mats[nome]
    var m := StandardMaterial3D.new()
    m.albedo_color = cor
    m.roughness = 0.7
    if cor.a < 1.0:
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    if nome.begins_with("brilho"):
        m.emission_enabled = true
        m.emission = cor
        m.emission_energy_multiplier = 1.6
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _mats[nome] = m
    return m


# ---------- adocao dos placeholders da Fase A ----------

func _registrar(id: String, no: Node3D, rotulo: String,
        tipo: String, local: String, raio: float,
        altura: float) -> Dictionary:
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4  # camada 3: interativo (mira)
    corpo.collision_mask = 0
    corpo.name = "CorpoRotina"
    corpo.set_meta("rotina_id", id)
    no.add_child(corpo)
    var forma := CollisionShape3D.new()
    var cilindro := CylinderShape3D.new()
    cilindro.radius = raio
    cilindro.height = altura
    forma.shape = cilindro
    forma.position = Vector3(0.0, altura * 0.5, 0.0)
    corpo.add_child(forma)
    var item := {
        "no": no, "forma": forma, "corpo": corpo,
        "rotulo": rotulo,
        "tipo": tipo, "local": local, "raio": raio,
        "altura": altura, "origem_pai": no.get_parent(),
        "origem_transform": no.transform,
        "destino": DESTINOS.get(id, ""),
        "estado": "crua", "porcoes": 2, "tempo": 0.0,
        "comida_id": "", "suja": false, "dono": "",
        "progresso": 0.0, "conteudo": null,
        # Ajuste 4: estado do cafe NA XICARA ("" vazio, "po",
        # "po_acucar", "pronto"); tempo so conta no micro
        # de porta fechada. Persiste no save (estado_save).
        # Save antigo pode trazer cafe no copo: continua
        # valendo ate beber/lavar (legado, nao quebra).
        "cafe": "", "tempo_cafe": 0.0,
        # suco servido no copo (garrafa da geladeira nao
        # acaba, igual caixa de cafe; volta pra geladeira)
        "suco": false,
        # panela: lista de ingredientes dentro (1 a 3, mesmo
        # destino); "comida_id" segue sendo o primeiro, p/
        # save antigo e consultas que ja existiam
        "conteudos": [],
        # K45: prato servido guarda a receita (id + nome ja
        # resolvido, incl. nome de domingo) p/ prompt e p/ a
        # reacao do filho ao terminar; panela deriva dos
        # conteudos, sem estado duplicado. Save antigo sem
        # as chaves = prato sem receita (mistura da casa)
        "receita": "", "prato_nome": "",
    }
    _itens[id] = item
    return item


func _adotar_comidas() -> void:
    for id in DESTINOS:
        if not _main._fase_a.tem_item(id):
            continue
        var dados: Dictionary = _main._fase_a.item(id)
        var origem: String = dados["origem"]
        var local := "geladeira"
        if origem.begins_with("freezer"):
            local = "freezer"
        _registrar(id, dados["no"], dados["rotulo"], "comida",
            local, 0.13, 0.20)


func _achar(raiz: Node, nome: String) -> Node3D:
    if raiz == null:
        return null
    if raiz.name == nome and raiz is Node3D:
        return raiz
    for filho in raiz.get_children():
        var achado := _achar(filho, nome)
        if achado:
            return achado
    return null


func _adotar_panela() -> void:
    if not _main._fase_a.tem_item("panela_guardada"):
        return
    var no: Node3D = _main._fase_a.item("panela_guardada")["no"]
    # sem tampa: o conteudo precisa ser lido de relance (A4)
    for nome in ["Panela_Tampa", "Panela_Pegador"]:
        var parte := _achar(no, nome)
        if parte:
            parte.visible = false
    var item := _registrar("panela_guardada", no, "panela",
        "panela", "armario_baixo", 0.15, 0.17)
    item["conteudo"] = _montar_conteudo(no, 0.082, 0.085)
    _atualizar_conteudo_panela()


## Lista 6 C3, prioridade 1: forma de forno acessivel
## (armario baixo -> bancada -> forno), mesmo fluxo/gesto
## da panela. Tigela do armario alto entra junto porque o
## recipiente generalizado deixa ela barata: sem fogo,
## monta salada de fruta/creme e serve nos pratos. A 2a
## tigela fica de reserva no armario, como copo/xicara.
func _adotar_recipientes_c3() -> void:
    if _main._fase_a.tem_item("forma_guardada"):
        var no_forma: Node3D = _main._fase_a.item(
            "forma_guardada")["no"]
        var forma := _registrar("forma_guardada", no_forma,
            "forma de forno", "forma", "armario_baixo",
            0.19, 0.09)
        forma["conteudo"] = _montar_conteudo(no_forma,
            0.13, 0.062)
        # conteudo retangular como a forma (0,38 x 0,28)
        (forma["conteudo"]["raiz"] as Node3D).scale = \
            Vector3(1.30, 1.0, 0.95)
        _atualizar_conteudo_recipiente("forma_guardada")
    if _main._fase_a.tem_item("tigelas_guardadas"):
        var tigelas: Node3D = _main._fase_a.item(
            "tigelas_guardadas")["no"]
        var instancias: Array = []
        for filho in tigelas.get_children():
            if filho is Node3D and filho.name != "Rotulo":
                instancias.append(filho)
        if not instancias.is_empty():
            var no_tigela: Node3D = instancias[
                instancias.size() - 1]
            var tigela := _registrar("tigela_guardada",
                no_tigela, "tigela", "tigela",
                "armario_alto", 0.09, 0.09)
            tigela["conteudo"] = _montar_conteudo(
                no_tigela, 0.065, 0.055)
            _atualizar_conteudo_recipiente(
                "tigela_guardada")


## Despensa C3: pacotes na ponta oeste da bancada norte
## (x 0,28/0,52, z -5,18..-5,78; a perna leste bloqueava
## o micro-ondas), pegaveis como comida da geladeira.
## Proposta visual p/ o Lukas aprovar no A/B: se a bancada
## encher, o lugar definitivo e decisao dele; o fluxo
## (pegar -> recipiente -> cozinhar -> servir -> mercado
## repoe) nao muda com o lugar. Cada pacote nasce com 2
## porcoes, igual item da geladeira.
const DESPENSA_C3 := [
    # [id, rotulo, cor, rotulo curto, posicao]
    ["arroz", "pacote de arroz", Color(0.95, 0.80, 0.25),
        "arroz", Vector3(0.28, 0.97, -5.78)],
    ["feijao", "pacote de feijão", Color(0.62, 0.42, 0.85),
        "feijão", Vector3(0.52, 0.97, -5.78)],
    ["pao_frances", "pão francês", Color(0.92, 0.72, 0.42),
        "pão", Vector3(0.28, 0.97, -5.58)],
    ["farinha_trigo", "farinha de trigo",
        Color(0.97, 0.94, 0.86), "farinha",
        Vector3(0.52, 0.97, -5.58)],
    ["farinha_mandioca", "farinha de mandioca",
        Color(0.94, 0.82, 0.58), "mandioca",
        Vector3(0.28, 0.97, -5.38)],
    ["chocolate_po", "chocolate em pó",
        Color(0.42, 0.26, 0.18), "chocolate",
        Vector3(0.52, 0.97, -5.38)],
    ["fermento", "fermento", Color(0.96, 0.62, 0.72),
        "fermento", Vector3(0.40, 0.97, -5.18)],
]

func _criar_despensa_c3() -> void:
    for dados in DESPENSA_C3:
        var id: String = dados[0]
        var pacote := Node3D.new()
        pacote.name = "Despensa_" + id
        pacote.position = dados[4]
        add_child(pacote)
        var cor: Color = dados[2]
        _mesh_cafe(pacote, "PacoteCorpo",
            Vector3(0.0, 0.09, 0.0), cor,
            Vector3(0.17, 0.18, 0.09))
        _mesh_cafe(pacote, "PacoteRotulo",
            Vector3(0.0, 0.085, 0.047),
            Color(1.0, 0.97, 0.90),
            Vector3(0.13, 0.09, 0.004))
        _rotulo_colado(pacote, "RotuloDespensa",
            String(dados[3]), Vector3(0.0, 0.085, 0.052),
            0.030)
        _registrar(id, pacote, String(dados[1]), "comida",
            "bancada", 0.09, 0.18)


func _adotar_louca() -> void:
    # 2 pratos do topo da pilha e 2 copos do armario alto viram
    # os lugares da mae e do filho (o resto fica de reserva)
    var pratos: Node3D = _main._fase_a.item("pratos_guardados")["no"]
    var instancias_prato: Array = []
    for filho in pratos.get_children():
        if filho is Node3D and filho.name != "Rotulo":
            instancias_prato.append(filho)
    var copos: Node3D = _main._fase_a.item("copos_guardados")["no"]
    var instancias_copo: Array = []
    for filho in copos.get_children():
        if filho is Node3D and filho.name != "Rotulo":
            instancias_copo.append(filho)
    var donos := ["mae", "filho"]
    for i in 2:
        if instancias_prato.size() > i:
            var no_prato: Node3D = instancias_prato[
                instancias_prato.size() - 1 - i]
            # altura = espacamento da pilha (0,024): cilindro
            # de 0,05 sobrepunha o prato de baixo e a mira lia
            # prato_filho mirando o prato_mae do topo (C6)
            var item := _registrar("prato_" + donos[i], no_prato,
                "prato d" + ("a mãe" if i == 0 else "o filho"),
                "prato", "armario_alto", 0.13, 0.024)
            item["dono"] = donos[i]
            item["estado"] = "limpo"
            item["conteudo"] = _montar_conteudo(no_prato,
                0.085, 0.028)
            _atualizar_conteudo_prato("prato_" + donos[i])
        if instancias_copo.size() > i:
            var no_copo: Node3D = instancias_copo[
                instancias_copo.size() - 1 - i]
            var item_copo := _registrar("copo_" + donos[i],
                no_copo, "copo d" + ("a mãe" if i == 0
                else "o filho"), "copo", "armario_alto",
                0.055, 0.12)
            item_copo["dono"] = donos[i]
            item_copo["estado"] = "limpo"
            item_copo["conteudo"] = _montar_conteudo_copo(
                no_copo)
            _atualizar_conteudo_copo("copo_" + donos[i])
    # xicaras da mae/filho: o cafe mora aqui, nao no copo
    # (a 3a xicara fica de reserva no armario, como o 3o copo)
    if _main._fase_a.tem_item("xicaras_guardadas"):
        var xicaras: Node3D = _main._fase_a.item(
            "xicaras_guardadas")["no"]
        var instancias_xicara: Array = []
        for filho in xicaras.get_children():
            if filho is Node3D and filho.name != "Rotulo":
                instancias_xicara.append(filho)
        for i in 2:
            if instancias_xicara.size() > i:
                var no_xicara: Node3D = instancias_xicara[
                    instancias_xicara.size() - 1 - i]
                var item_xicara := _registrar(
                    "xicara_" + donos[i], no_xicara,
                    "xícara d" + ("a mãe" if i == 0
                    else "o filho"), "xicara",
                    "armario_alto", 0.06, 0.09)
                item_xicara["dono"] = donos[i]
                item_xicara["estado"] = "limpo"
                # disco menor e mais baixo que o do copo:
                # a xicara tem 0,07 de altura (xicara.glb)
                item_xicara["conteudo"] = \
                    _montar_conteudo_copo(no_xicara,
                        0.030, 0.058)
                _atualizar_conteudo_copo("xicara_" + donos[i])
    # talheres da mae/filho sobre a caixa de talheres guardados
    var alto := _achar(_main._cozinha, "Modulo_armario_alto")
    var cena_talheres: PackedScene = load(
        DIR_COZINHA + "talheres.glb")
    if alto and cena_talheres:
        for i in 2:
            var no_talher: Node3D = cena_talheres.instantiate()
            no_talher.name = "Rotina_talher_" + donos[i]
            no_talher.position = Vector3(
                -0.54 + i * 0.24, 0.466, -0.03)
            alto.add_child(no_talher)
            var item_talher := _registrar("talher_" + donos[i],
                no_talher, "talheres d" + ("a mãe" if i == 0
                else "o filho"), "talher", "armario_alto",
                0.10, 0.05)
            item_talher["dono"] = donos[i]
            item_talher["estado"] = "limpo"


## ---------- Ajuste 4 + K44: cafe completo ----------
## Pedido do Lukas: caixa com nome "cafe" -> xicara, acucar
## (obrigatorio) -> xicara, micro-ondas, pronto automatico,
## beber (2026-12-28: era copo, ele corrigiu -- existe
## xicara, cafe vai nela; copo fica pra agua e suco).
## K44 (2026-12-28): ordem logica de cozinha -- o
## ingrediente vai ate o recipiente, nao o contrario.
## Xicara limpa do armario alto POUSADA na bancada/mesa,
## pegar a caixa de cafe, E mirando a xicara poe o cafe,
## devolver a caixa (F ou pousar), pegar o pote de acucar,
## E mirando a xicara poe o acucar, devolver o pote, pegar
## a xicara e micro-ondas. Pegar caixa/pote e livre (como
## a garrafa de suco); quem recusa ensinando e o despejar
## fora de ordem e o gesto antigo (xicara na mao mirando a
## caixa/pote nao aplica mais: prompt manda pousar a
## xicara e pegar o ingrediente). Save antigo no meio do
## fluxo (xicara/copo com "po"/"po_acucar"/"pronto", na
## mao ou pousado) termina igual: o estado mora no
## recipiente (campo "cafe"), nao no gesto.
## Trio na bancada norte sobre o armario baixo
## (relatorio visual, secao 3): caixa (3,02; 5,68), pote de
## acucar (3,30; 5,68), xicara na fileira da frente quando
## pousada (3,14; 5,42). Rotulo COLADO na embalagem
## (Label3D fixo na frente sul, sem billboard -- nao e
## texto flutuante do Ajuste 1). Pastel leve, sem sombra
## propria, sem estoque/consumo: caixa e pote voltam pra
## bancada (F) e nao somem.

func _mesh_cafe(pai: Node3D, nome: String, pos: Vector3,
        cor: Color, caixa_tam := Vector3.ZERO,
        raio := 0.0, altura := 0.0,
        tampa_cima := true, tampa_baixo := true) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = nome
    if caixa_tam != Vector3.ZERO:
        var caixa := BoxMesh.new()
        caixa.size = caixa_tam
        mi.mesh = caixa
    else:
        var cilindro := CylinderMesh.new()
        cilindro.top_radius = raio
        cilindro.bottom_radius = raio
        cilindro.height = altura
        cilindro.radial_segments = 10
        cilindro.rings = 1
        cilindro.cap_top = tampa_cima
        cilindro.cap_bottom = tampa_baixo
        mi.mesh = cilindro
    mi.position = pos
    mi.material_override = _mat(nome, cor)
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pai.add_child(mi)
    return mi


func _rotulo_colado(pai: Node3D, nome: String, texto: String,
        pos: Vector3, tamanho: float) -> Label3D:
    var rotulo := Label3D.new()
    rotulo.name = nome
    rotulo.text = texto
    rotulo.position = pos
    rotulo.pixel_size = tamanho / 64.0
    rotulo.font_size = 64
    rotulo.modulate = Color(0.29, 0.20, 0.15)  # marrom cafe
    rotulo.outline_size = 0
    # sem billboard: etiqueta colada, frente sul (+Z)
    pai.add_child(rotulo)
    return rotulo


func _criar_cafe_bancada() -> void:
    var caixa := Node3D.new()
    caixa.name = "CaixaCafe"
    caixa.position = Vector3(3.02, 0.97, -5.68)
    add_child(caixa)
    _mesh_cafe(caixa, "CaixaCafeCorpo",
        Vector3(0.0, 0.13, 0.0), Color(0.78, 0.61, 0.48),
        Vector3(0.20, 0.26, 0.10))
    _mesh_cafe(caixa, "CaixaCafeFaixaRosa",
        Vector3(0.0, 0.235, 0.0), Color(0.91, 0.64, 0.71),
        Vector3(0.204, 0.05, 0.104))
    _mesh_cafe(caixa, "CaixaCafeFaixaCreme",
        Vector3(0.0, 0.14, 0.052), Color(1.0, 0.95, 0.86),
        Vector3(0.17, 0.11, 0.004))
    _rotulo_colado(caixa, "RotuloCafe", "café",
        Vector3(0.0, 0.14, 0.056), 0.055)
    var item_caixa := _registrar("caixa_cafe", caixa,
        "caixa de café", "ingrediente_cafe", "bancada",
        0.10, 0.26)
    item_caixa["estado"] = "fixo"
    var pote := Node3D.new()
    pote.name = "PoteAcucar"
    pote.position = Vector3(3.30, 0.97, -5.68)
    add_child(pote)
    _mesh_cafe(pote, "PoteAcucarCorpo",
        Vector3(0.0, 0.065, 0.0), Color(0.97, 0.91, 0.93),
        Vector3.ZERO, 0.055, 0.13, false, false)
    _mesh_cafe(pote, "PoteAcucarTampa",
        Vector3(0.0, 0.14, 0.0), Color(0.50, 0.82, 0.85),
        Vector3.ZERO, 0.058, 0.02, true, false)
    _rotulo_colado(pote, "RotuloAcucar", "açúcar",
        Vector3(0.0, 0.07, 0.057), 0.026)
    var item_pote := _registrar("pote_acucar", pote,
        "pote de açúcar", "ingrediente_cafe", "bancada",
        0.055, 0.15)
    item_pote["estado"] = "fixo"


## Disco + vapor do recipiente de bebida, copo ou xicara
## (sem os pedacos da panela/prato: cafe/suco e liquido,
## e o trio inteiro fica < 250 tris).
func _montar_conteudo_copo(pai: Node3D,
        raio_disco := 0.032,
        altura_disco := 0.105) -> Dictionary:
    var raiz := Node3D.new()
    raiz.name = "ConteudoCopo"
    pai.add_child(raiz)
    var disco := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = raio_disco
    mesh.bottom_radius = raio_disco
    mesh.height = 0.02
    mesh.radial_segments = 10
    mesh.rings = 1
    mesh.cap_bottom = false
    disco.mesh = mesh
    disco.position = Vector3(0.0, altura_disco, 0.0)
    disco.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    raiz.add_child(disco)
    # vapor curto e largo: visivel sem atravessar o teto
    # do micro-ondas (o cone alto vazava por cima da caixa)
    var vapor := Node3D.new()
    vapor.name = "Vapor"
    vapor.position.y = altura_disco + 0.02
    raiz.add_child(vapor)
    var fumacas: Array = []
    for i in 2:
        var fumaca := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius = 0.016
        cone.bottom_radius = 0.032
        cone.height = 0.06
        cone.radial_segments = 6
        cone.rings = 1
        cone.cap_top = false
        cone.cap_bottom = false
        fumaca.mesh = cone
        fumaca.position = Vector3(-0.02 + i * 0.04,
            i * 0.03, 0.0)
        fumaca.scale = Vector3(1.15, 1.1, 1.15)
        fumaca.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        vapor.add_child(fumaca)
        fumacas.append(fumaca)
    return {"raiz": raiz, "disco": disco, "pedacos": [],
        "vapor": vapor, "fumacas": fumacas,
        "altura_vapor": altura_disco + 0.02}


## Ajuste pre-Lista4 (Lukas): louca suja sem circulo/disco
## de sujeira -- o prato e o copo (e a xicara, mesmo caminho)
## pintam de marrom; lavar restaura o material original.
## Guarda o material_override original de cada malha da
## peca (null = material do GLB) na primeira pintura.
func _pintar_louca_suja(item: Dictionary, suja: bool) -> void:
    var no: Node3D = item["no"]
    if not item.has("mats_originais"):
        var originais := {}
        var pilha: Array = [no]
        while not pilha.is_empty():
            var parte: Node = pilha.pop_back()
            if String(parte.name).begins_with("Conteudo"):
                continue  # disco/vapor nao sao a louca
            if parte is MeshInstance3D:
                originais[parte.get_instance_id()] = \
                    (parte as MeshInstance3D).material_override
            pilha.append_array(parte.get_children())
        item["mats_originais"] = originais
    var marrom := _mat("louca_suja_marrom",
        Color(0.45, 0.32, 0.18))
    var pilha2: Array = [no]
    while not pilha2.is_empty():
        var parte2: Node = pilha2.pop_back()
        if String(parte2.name).begins_with("Conteudo"):
            continue
        if parte2 is MeshInstance3D:
            var mi := parte2 as MeshInstance3D
            mi.material_override = marrom if suja else \
                item["mats_originais"].get(
                    parte2.get_instance_id())
        pilha2.append_array(parte2.get_children())


func _atualizar_conteudo_copo(id: String) -> void:
    if not _itens.has(id):
        return
    var item: Dictionary = _itens[id]
    if String(item.get("cafe", "")) != "":
        _pintar_louca_suja(item, false)
        _aplicar_conteudo(item["conteudo"],
            "cafe_" + String(item["cafe"]))
    elif bool(item.get("suco", false)):
        _pintar_louca_suja(item, false)
        _aplicar_conteudo(item["conteudo"], "suco")
    elif item["estado"] == "sujo":
        _aplicar_conteudo(item["conteudo"], "limpo")
        _pintar_louca_suja(item, true)
    else:
        _pintar_louca_suja(item, false)
        _aplicar_conteudo(item["conteudo"], "limpo")


## "xícara" ou "copo", p/ prompt falar do recipiente certo.
func _nome_recipiente(item: Dictionary) -> String:
    return "xícara" if item["tipo"] == "xicara" else "copo"


## "na xícara" / "no copo" (copo so legado de save antigo).
func _no_recipiente(item: Dictionary) -> String:
    return "na xícara" if item["tipo"] == "xicara" \
        else "no copo"


## Estado do cafe no recipiente: "" / "po" / "po_acucar" /
## "pronto". Nome antigo (cafe_do_copo) mantido: main/logica
## e a suite ja chamam assim; vale p/ xicara e p/ copo de
## save antigo.
func cafe_do_copo(id: String) -> String:
    return String(_itens[id].get("cafe", "")) \
        if _itens.has(id) else ""


func cafe_do_recipiente(id: String) -> String:
    return cafe_do_copo(id)


## Cafe pronto na mao (xicara; copo so legado de save
## antigo). Nome antigo mantido p/ main/logica.
func copo_pronto_na_mao() -> bool:
    return _carregando != "" and _itens.has(_carregando) \
        and _itens[_carregando]["tipo"] in ["xicara", "copo"] \
        and cafe_do_copo(_carregando) == "pronto"


func cafe_pronto_na_mao() -> bool:
    return copo_pronto_na_mao()


## Ajuste 5: por que nao da pra beber agua agora, ou "" se
## o copo na mao esta limpo e vazio. Mesmo motivo no prompt
## da pia e na recusa do T (regra C5): sem copo, copo sujo,
## com suco ou com cafe, o prompt ensina o que falta em vez
## de sumir. Agua e SO com copo: xicara e pro cafe. Beber
## agua nao suja o copo: continua limpo na mao.
func motivo_agua_copo() -> String:
    if _carregando == "" or not _itens.has(_carregando):
        return "Água só com copo — pegue um copo limpo " \
            + "no armário alto"
    var item: Dictionary = _itens[_carregando]
    if item["tipo"] == "xicara":
        return "Água só com copo — xícara é pro café; " \
            + "pegue um copo limpo no armário alto"
    if item["tipo"] != "copo":
        return "Água só com copo limpo na mão — %s " \
            % item["rotulo"] + "continua na mão"
    if bool(item.get("suco", false)):
        return "Copo com suco — bebe o suco (E) ou lava " \
            + "antes da água"
    var cafe := cafe_do_copo(_carregando)
    if cafe == "pronto":
        return "Copo com café pronto — bebe o café ou " \
            + "lava antes da água"
    if cafe != "":
        return "Copo com café — termina o café ou lava " \
            + "antes da água"
    if item["estado"] != "limpo":
        return "Copo sujo não serve pra água — pousa na " \
            + "pia (E) e lava (T) primeiro"
    return ""


func copo_limpo_vazio_na_mao() -> bool:
    return motivo_agua_copo() == ""


## Recipiente pousado (bancada/mesa) pronto pra receber o
## proximo ingrediente: cafe_esperado "" = xicara limpa
## vazia (cafe novo so na xicara); "po" = xicara ou copo
## de save antigo esperando o acucar. "" = nenhum.
func _recipiente_cafe_pousado(cafe_esperado: String) -> String:
    for id in ["xicara_mae", "xicara_filho",
            "copo_mae", "copo_filho"]:
        if not _itens.has(id):
            continue
        var item: Dictionary = _itens[id]
        if item["local"] not in ["bancada", "mesa"]:
            continue
        if item["estado"] == "sujo" \
                or bool(item.get("suco", false)):
            continue
        if cafe_esperado == "" and item["tipo"] != "xicara":
            continue
        if cafe_do_copo(id) == cafe_esperado:
            return id
    return ""


## K44: gesto antigo recusado ensinando -- com outra coisa
## na mao, mirar a caixa/pote nao aplica o ingrediente na
## xicara da mao; o prompt manda pousar a xicara e pegar o
## ingrediente. Maos vazias: "" (pegar e livre, igual a
## garrafa de suco; a ordem quem guarda e o despejar).
## Mesmo motivo no prompt e na recusa (regra C5).
func _motivo_ingrediente(id: String) -> String:
    if _carregando == "" or _carregando == id:
        return ""
    var eh_cafe := id == "caixa_cafe"
    var item: Dictionary = _itens[_carregando]
    if item["tipo"] == "ingrediente_cafe":
        return "Devolva %s (F) primeiro — um ingrediente " \
            % item["rotulo"] + "de cada vez"
    var cafe := cafe_do_copo(_carregando) \
        if item["tipo"] in ["xicara", "copo"] else ""
    if item["tipo"] == "copo" and cafe == "":
        return "Café vai na xícara — pegue uma xícara " \
            + "limpa no armário alto (copo é pra água/suco)"
    if item["tipo"] not in ["xicara", "copo"]:
        return "Pra fazer café: xícara limpa do armário " \
            + "alto pousada na bancada, depois pegue a " \
            + "caixa — %s continua na mão" % item["rotulo"]
    var nome := _nome_recipiente(item)
    if item["estado"] == "sujo":
        return "%s %s não entra — lave na pia " % [
            nome.capitalize(),
            "suja" if item["tipo"] == "xicara" else "sujo"] \
            + "primeiro (E mirando a pia, depois T lava)"
    if cafe == "pronto":
        return "Café já pronto %s — E/T bebe" \
            % _no_recipiente(item)
    if cafe == "po_acucar":
        return "Café e açúcar já estão %s — " \
            % _no_recipiente(item) \
            + "micro-ondas de porta aberta"
    if eh_cafe:
        if cafe == "po":
            return "Já tem café %s — pouse a %s na " % [
                _no_recipiente(item), nome] \
                + "bancada e pegue o pote de açúcar"
        return "Pouse a xícara na bancada e pegue a " \
            + "caixa de café — o café vai até a xícara"
    if cafe == "":
        return "Primeiro o café: pouse a xícara na " \
            + "bancada e pegue a caixa de café"
    return "Pouse a %s na bancada e pegue o pote de " \
        % nome + "açúcar — o açúcar vai até a xícara"


## K44: por que nao da pra despejar o ingrediente da mao
## neste recipiente pousado, ou "". Cafe novo so na
## xicara limpa; copo com cafe de save antigo pode
## terminar o fluxo (acucar/micro/beber) sem quebrar.
func _motivo_despejar(recipiente_id: String) -> String:
    var eh_cafe := _carregando == "caixa_cafe"
    if not _itens.has(recipiente_id):
        return "O ingrediente vai na xícara pousada"
    var item: Dictionary = _itens[recipiente_id]
    if item["tipo"] not in ["xicara", "copo"]:
        return "%s vai na xícara pousada na bancada" \
            % ("Café" if eh_cafe else "Açúcar")
    var nome := _nome_recipiente(item)
    var cafe := cafe_do_copo(recipiente_id)
    if item["local"] not in ["bancada", "mesa"]:
        return "Pouse a %s na bancada primeiro — o " \
            % nome + "ingrediente vai até ela"
    if item["estado"] == "sujo":
        return "%s %s não entra — lave na pia " % [
            nome.capitalize(),
            "suja" if item["tipo"] == "xicara" else "sujo"] \
            + "primeiro (pegue a %s, E mirando a pia)" % nome
    if bool(item.get("suco", false)):
        return "%s tem suco — bebe ou lava antes do café" \
            % nome.capitalize()
    if cafe == "pronto":
        return "Café já pronto %s — pegue a %s e beba (E/T)" \
            % [_no_recipiente(item), nome]
    if eh_cafe:
        if item["tipo"] == "copo" and cafe == "":
            return "Café vai na xícara — copo é pra " \
                + "água/suco; xícara limpa no armário alto"
        if cafe == "po":
            return "Já tem café %s — devolva a caixa (F) " \
                % _no_recipiente(item) \
                + "e pegue o pote de açúcar"
        if cafe == "po_acucar":
            return "Café e açúcar já estão %s — devolva " \
                % _no_recipiente(item) \
                + "a caixa (F) e pegue a xícara pro micro"
        return ""
    if cafe == "":
        return "Primeiro o café: devolva o pote (F) e " \
            + "pegue a caixa de café"
    if cafe == "po_acucar":
        return "Já tem açúcar %s — devolva o pote (F), " \
            % _no_recipiente(item) \
            + "pegue a xícara e ponha no micro-ondas"
    return ""


## Despejar o ingrediente da mao no recipiente pousado.
## O ingrediente continua na mao (devolver com F ou
## pousar na bancada/mesa): nada some nem teleporta.
func _aplicar_ingrediente(recipiente_id: String) -> bool:
    _ultimo_motivo = _motivo_despejar(recipiente_id)
    if _ultimo_motivo != "":
        return false
    var eh_cafe := _carregando == "caixa_cafe"
    var item: Dictionary = _itens[recipiente_id]
    item["cafe"] = "po" if eh_cafe else "po_acucar"
    item["tempo_cafe"] = 0.0
    _atualizar_conteudo_copo(recipiente_id)
    _gesto(&"despejar_cozinha")  # K45: mao inclina a caixa/pote
    Audio.efeito("confirme", -5.0, true)
    aviso.emit("Café %s — devolva a caixa (F) e pegue o "
        % _no_recipiente(item) + "açúcar (pote ao lado)"
        if eh_cafe else
        "Açúcar %s — devolva o pote (F), pegue a xícara "
        % _no_recipiente(item)
        + "e ponha no micro-ondas (porta aberta)")
    atualizar_fantasma()
    return true


## Proximo passo do cafe, curto, p/ prompt da bancada
## (main) e guia de carregando: ensina a ordem K44 sem
## texto explicativo novo.
func passo_cafe() -> String:
    if copo_pronto_na_mao():
        return "E/T — beber o café pronto"
    if _carregando == "caixa_cafe":
        if _recipiente_cafe_pousado("") != "":
            return "Caixa de café — E mirando a xícara " \
                + "põe o café nela"
        if _recipiente_cafe_pousado("po") != "":
            return "Café já na xícara — F devolve a caixa " \
                + "e pegue o pote de açúcar"
        return "Caixa de café — xícara limpa do armário " \
            + "alto pousada na bancada primeiro (F devolve)"
    if _carregando == "pote_acucar":
        if _recipiente_cafe_pousado("po") != "":
            return "Pote de açúcar — E mirando a xícara " \
                + "põe o açúcar nela (obrigatório)"
        if _recipiente_cafe_pousado("po_acucar") != "":
            return "Açúcar já na xícara — F devolve o " \
                + "pote e pegue a xícara pro micro-ondas"
        return "Pote de açúcar — primeiro o café na " \
            + "xícara pousada (F devolve o pote)"
    if _carregando != "" and _itens.has(_carregando):
        var item: Dictionary = _itens[_carregando]
        if item["tipo"] in ["xicara", "copo"]:
            var nome := _nome_recipiente(item)
            if item["estado"] == "sujo":
                return "%s %s — lave na pia (E mirando a " % [
                    nome.capitalize(),
                    "suja" if item["tipo"] == "xicara"
                    else "sujo"] + "pia, depois T lava)"
            match cafe_do_copo(_carregando):
                "po":
                    return "Café %s — pouse na bancada e " \
                        % _no_recipiente(item) \
                        + "pegue o pote de açúcar"
                "po_acucar":
                    return "Café com açúcar — micro-ondas " \
                        + "de porta aberta, depois feche"
            if item["tipo"] == "xicara":
                return "Xícara limpa — pouse na bancada " \
                    + "e pegue a caixa de café"
            return "Café vai na xícara — pegue uma " \
                + "xícara limpa no armário alto " \
                + "(copo é pra água/suco)"
    for id in ["xicara_mae", "xicara_filho",
            "copo_mae", "copo_filho"]:
        if not _itens.has(id):
            continue
        var cafe := cafe_do_copo(id)
        var local: String = _itens[id]["local"]
        if cafe == "pronto" and local == "microondas":
            return "Café pronto no micro-ondas — abra a " \
                + "porta e pegue a xícara"
        if cafe == "po_acucar" and local == "microondas":
            return "Café no micro-ondas — feche a porta " \
                + "que fica pronto sozinho"
        if cafe == "po" and local in ["bancada", "mesa"]:
            return "Café na xícara — pegue o pote de " \
                + "açúcar e ponha nela"
        if cafe == "po_acucar" \
                and local in ["bancada", "mesa"]:
            return "Café com açúcar na xícara — pegue a " \
                + "xícara e ponha no micro-ondas"
        if cafe == "pronto" and local in ["bancada", "mesa"]:
            return "Café pronto na xícara — pegue e beba (E/T)"
    if _recipiente_cafe_pousado("") != "":
        return "Xícara limpa pousada — pegue a caixa de " \
            + "café e ponha o café nela"
    return "Café: pegue uma xícara limpa no armário alto, " \
        + "pouse na bancada → pegue a caixa de café → " \
        + "açúcar → micro-ondas"


## Beber o cafe pronto da mao: recipiente fica sujo (lavar
## zera). Quem paga o efeito K37 e a logica, so aqui
## (main/logica observam o beber; preparar/esquentar nao
## paga nada).
func beber_cafe() -> bool:
    if not copo_pronto_na_mao():
        _ultimo_motivo = "Sem café pronto na mão — xícara " \
            + "limpa pousada → caixa de café → açúcar → " \
            + "micro-ondas"
        return false
    var id := _carregando
    var item: Dictionary = _itens[id]
    item["cafe"] = ""
    item["tempo_cafe"] = 0.0
    item["estado"] = "sujo"
    _atualizar_conteudo_copo(id)
    cafe_bebido.emit(id)
    atualizar_fantasma()
    return true


## ---------- suco: garrafa da geladeira -> copo -> beber --
## Garrafa nao acaba (igual caixa de cafe) e volta pra
## geladeira (F ou fantasma na origem). Servir nos dois
## sentidos: garrafa na mao + E mirando copo limpo pousado,
## ou copo limpo na mao + E mirando a garrafa. Beber e E
## com o copo na mao (igual cafe pronto: nao pousa, F
## guarda); filho bebe o copo dele sentado na mesa
## (_processar_comer). Efeito: sinal suco_bebido, a logica
## paga sede/fome -- servir nao paga nada.

func suco_na_mao() -> bool:
    return _carregando != "" and _itens.has(_carregando) \
        and _itens[_carregando]["tipo"] == "copo" \
        and bool(_itens[_carregando].get("suco", false))


## Por que nao da pra servir suco neste recipiente, ou "".
func _motivo_servir_suco(copo_id: String) -> String:
    if not _itens.has(copo_id):
        return "Suco vai num copo limpo"
    var copo: Dictionary = _itens[copo_id]
    if copo["tipo"] == "xicara":
        return "Suco vai no copo — xícara é pro café"
    if copo["tipo"] != "copo":
        return "Suco vai num copo limpo (armário alto)"
    if bool(copo.get("suco", false)):
        return "%s já tem suco — pegue e beba (E)" \
            % copo["rotulo"].capitalize()
    if cafe_do_copo(copo_id) != "":
        return "%s tem café — termina ou lava antes do suco" \
            % copo["rotulo"].capitalize()
    if copo["estado"] != "limpo":
        return "%s sujo não serve — lave na pia primeiro" \
            % copo["rotulo"].capitalize()
    if copo["local"] in ["armario_alto", "pia",
            "microondas", "consumida"]:
        return "Tire o %s daí e pouse na bancada/mesa " \
            % copo["rotulo"] + "pra servir o suco"
    return ""


func _servir_suco(copo_id: String) -> bool:
    _ultimo_motivo = _motivo_servir_suco(copo_id)
    if _ultimo_motivo != "":
        return false
    var copo: Dictionary = _itens[copo_id]
    copo["suco"] = true
    copo["progresso"] = 0.0
    _atualizar_conteudo_copo(copo_id)
    _gesto(&"despejar_cozinha")  # K45: garrafa inclina no copo
    Audio.efeito("confirme", -5.0, true)
    if copo_id == _carregando:
        aviso.emit("Suco no copo — E bebe")
    elif copo["dono"] == "filho" and copo["local"] == "mesa":
        aviso.emit("Suco no %s — ele vem sentar pra beber; " \
            % copo["rotulo"]
            + "garrafa volta pra geladeira (F)")
        _chamar_filho_pra_suco()
    else:
        aviso.emit("Suco no %s — pegue e beba (E); garrafa " \
            % copo["rotulo"]
            + "volta pra geladeira (F)")
    atualizar_fantasma()
    return true


## Beber o suco do copo na mao: copo fica sujo (lavar zera).
func beber_suco() -> bool:
    if not suco_na_mao():
        _ultimo_motivo = "Sem suco na mão — garrafa da " \
            + "geladeira → E num copo limpo → beber (E)"
        return false
    var id := _carregando
    var item: Dictionary = _itens[id]
    item["suco"] = false
    item["estado"] = "sujo"
    _atualizar_conteudo_copo(id)
    if _jogador and _jogador.has_method("tocar_animacao"):
        _jogador.tocar_animacao(&"preparar_bebida")
    aviso.emit("Bebeu o suco — copo sujo vai pra pia")
    suco_bebido.emit("mae")
    atualizar_fantasma()
    return true


## Copo do filho com suco na mesa, perto da cadeira dele:
## chama pra sentar (mesmas guardas do prato servido).
func _suco_filho_valido() -> bool:
    return _itens.has("copo_filho") \
        and bool(_itens["copo_filho"].get("suco", false)) \
        and _itens["copo_filho"]["local"] == "mesa" \
        and _main._pecas["mesa_jantar"]["colocada"] \
        and _main._pecas[CADEIRA_FILHO]["colocada"] \
        and Vector2((_itens["copo_filho"]["no"] as Node3D)
            .global_position.x,
            (_itens["copo_filho"]["no"] as Node3D)
            .global_position.z).distance_to(Vector2(
            (_main._pecas[CADEIRA_FILHO]["no"] as Node3D)
            .global_position.x,
            (_main._pecas[CADEIRA_FILHO]["no"] as Node3D)
            .global_position.z)) <= 0.80


func _chamar_filho_pra_suco() -> void:
    var filho = _main._filho
    if filho == null or not filho.ativo \
            or filho.esta_dormindo() \
            or filho.fase_dormir() != "":
        return
    if not _suco_filho_valido():
        return
    if filho.sentado_em == CADEIRA_FILHO:
        return
    if filho.has_method("assento_alvo") \
            and filho.assento_alvo() == CADEIRA_FILHO \
            and filho.fase_sentar() in ["andando", "subindo"]:
        return
    if filho.has_method("sentar_em"):
        filho.sentar_em(CADEIRA_FILHO, 30.0)


## C7: pote e tigela do gato ganham mira; a racao e um item
## que sai do pote, vai na mao e enche a tigela.
func _criar_racao_e_gato() -> void:
    var pote: Node3D = _main._fase_a.item("pote_racao")["no"]
    var corpo_pote := _achar(pote, "CorpoPoteRacao")
    if corpo_pote:
        corpo_pote.set_meta("rotina_id", "pote_racao")
    var tigela: Node3D = _main._fase_a.item("tigela_gato")["no"]
    var corpo := StaticBody3D.new()
    corpo.collision_layer = 4
    corpo.collision_mask = 0
    corpo.name = "CorpoTigelaGato"
    corpo.set_meta("rotina_id", "tigela_gato")
    tigela.add_child(corpo)
    var forma := CollisionShape3D.new()
    var cilindro := CylinderShape3D.new()
    cilindro.radius = 0.15
    cilindro.height = 0.10
    forma.shape = cilindro
    forma.position = Vector3(0.0, 0.05, 0.0)
    corpo.add_child(forma)
    var racao := Node3D.new()
    racao.name = "Rotina_racao"
    racao.visible = false
    add_child(racao)
    var tigela_racao := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.085
    mesh.bottom_radius = 0.06
    mesh.height = 0.055
    mesh.radial_segments = 10
    tigela_racao.mesh = mesh
    tigela_racao.position = Vector3(0.0, 0.028, 0.0)
    tigela_racao.material_override = _mat("racao_tigela",
        Color(0.92, 0.45, 0.55))
    tigela_racao.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    racao.add_child(tigela_racao)
    var graos := MeshInstance3D.new()
    var mesh_graos := CylinderMesh.new()
    mesh_graos.top_radius = 0.072
    mesh_graos.bottom_radius = 0.072
    mesh_graos.height = 0.02
    mesh_graos.radial_segments = 10
    graos.mesh = mesh_graos
    graos.position = Vector3(0.0, 0.058, 0.0)
    graos.material_override = _mat("racao_graos",
        Color(0.45, 0.30, 0.16))
    graos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    racao.add_child(graos)
    # Ajuste 1: sem rotulo "RAÇÃO" flutuando na mao;
    # tigela + graos leem sozinhos e o prompt nomeia.
    var item := _registrar("racao", racao, "ração do gato",
        "racao", "pote", 0.09, 0.08)
    item["estado"] = "no_pote"


## Brilhos de leitura: boca do fogao acesa, forno e display do
## micro enquanto cozinha (sem luz nova, so emissivo).
func _criar_brilhos() -> void:
    _boca_glow = _disco_brilho(0.085, Color(1.0, 0.45, 0.10))
    _boca_glow.position = BOCAS[1] + Vector3(0.0, 0.006, 0.0)
    _forno_glow = _disco_brilho(0.16, Color(1.0, 0.55, 0.15))
    _forno_glow.position = Vector3(1.05, 0.45, -5.80)
    _forno_glow.rotation.x = PI / 2.0
    _micro_glow = MeshInstance3D.new()
    var caixa := BoxMesh.new()
    caixa.size = Vector3(0.07, 0.03, 0.006)
    _micro_glow.mesh = caixa
    _micro_glow.material_override = _mat("brilho_micro",
        Color(0.35, 1.0, 0.55))
    _micro_glow.cast_shadow = \
        GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _micro_glow.visible = false
    if _main._pecas.has("microondas"):
        var micro: Node3D = _main._pecas["microondas"]["no"]
        micro.add_child(_micro_glow)
        _micro_glow.position = Vector3(0.205, 0.255, 0.178)


func _disco_brilho(raio: float, cor: Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = raio
    mesh.bottom_radius = raio
    mesh.height = 0.008
    mesh.radial_segments = 14
    mi.mesh = mesh
    mi.material_override = _mat("brilho_" + str(cor), cor)
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.visible = false
    add_child(mi)
    return mi


## Conteudo visual da panela/prato (molde da amostra A4):
## disco + pedacos cuja cor muda com o estado, vapor leve.
func _montar_conteudo(pai: Node3D, raio: float,
        altura: float) -> Dictionary:
    var raiz := Node3D.new()
    raiz.name = "ConteudoRotina"
    pai.add_child(raiz)
    var disco := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = raio
    mesh.bottom_radius = raio
    mesh.height = 0.024
    mesh.radial_segments = 12
    disco.mesh = mesh
    disco.position = Vector3(0.0, altura, 0.0)
    disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    raiz.add_child(disco)
    var pedacos: Array = []
    var posicoes := [Vector2(-0.4, -0.25), Vector2(0.05, -0.45),
        Vector2(0.45, -0.2), Vector2(-0.5, 0.25),
        Vector2(0.0, 0.1), Vector2(0.5, 0.35),
        Vector2(0.1, 0.55)]
    for p in posicoes:
        var pedaco := MeshInstance3D.new()
        var esfera := SphereMesh.new()
        esfera.radius = raio * 0.27
        esfera.height = raio * 0.54
        esfera.radial_segments = 6
        esfera.rings = 3
        pedaco.mesh = esfera
        pedaco.position = Vector3(p.x * raio, altura + 0.016,
            p.y * raio)
        pedaco.scale = Vector3(1.0, 0.65, 1.0)
        pedaco.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        raiz.add_child(pedaco)
        pedacos.append(pedaco)
    var vapor := Node3D.new()
    vapor.name = "Vapor"
    vapor.position.y = altura + 0.07
    raiz.add_child(vapor)
    var fumacas: Array = []
    for i in 3:
        var fumaca := MeshInstance3D.new()
        var esfera2 := SphereMesh.new()
        esfera2.radius = 0.028
        esfera2.height = 0.056
        esfera2.radial_segments = 8
        esfera2.rings = 5
        fumaca.mesh = esfera2
        fumaca.position = Vector3(-0.035 + i * 0.035,
            i * 0.05, 0)
        fumaca.scale = Vector3(0.8, 1.5, 0.8)
        fumaca.cast_shadow = \
            GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        vapor.add_child(fumaca)
        fumacas.append(fumaca)
    return {"raiz": raiz, "disco": disco, "pedacos": pedacos,
        "vapor": vapor, "fumacas": fumacas,
        "altura_vapor": altura + 0.07}


func _aplicar_conteudo(conteudo: Dictionary, estado: String,
        fracao := 1.0) -> void:
    if conteudo.is_empty():
        return
    var raiz: Node3D = conteudo["raiz"]
    if estado in ["vazia", "limpo", ""]:
        raiz.visible = false
        return
    raiz.visible = true
    var cores := {
        "crua": Color(0.92, 0.72, 0.62),
        "na_panela": Color(0.94, 0.55, 0.30),
        "cozinhando": Color(0.94, 0.58, 0.26),
        "pronta": Color(0.96, 0.72, 0.28),
        "passada": Color(0.24, 0.16, 0.11),
        "suja": Color(0.38, 0.28, 0.18),
        "sujo": Color(0.45, 0.36, 0.24),
        "cafe_po": Color(0.36, 0.23, 0.15),
        "cafe_po_acucar": Color(0.42, 0.27, 0.17),
        "cafe_pronto": Color(0.29, 0.18, 0.13),
        "suco": Color(0.98, 0.58, 0.16),
    }
    var mat := _mat("comida_" + estado,
        cores.get(estado, Color(0.9, 0.7, 0.4)))
    (conteudo["disco"] as MeshInstance3D).material_override = mat
    var pedacos: Array = conteudo["pedacos"]
    for i in pedacos.size():
        var pedaco := pedacos[i] as MeshInstance3D
        pedaco.material_override = mat
        pedaco.visible = estado not in ["suja", "sujo"] \
            and float(i) < ceilf(fracao * pedacos.size())
    (conteudo["disco"] as MeshInstance3D).scale = Vector3(
        maxf(fracao, 0.25), 1.0, maxf(fracao, 0.25)) \
        if estado not in ["suja", "sujo"] else Vector3.ONE
    var vapor: Node3D = conteudo["vapor"]
    vapor.visible = estado in ["cozinhando", "pronta",
        "passada", "cafe_pronto"]
    # cafe pronto: vapor azulado e mais opaco (o branco
    # sumia contra o fundo claro do micro) e mais largo/
    # curto que o da panela (nao atravessa o teto do micro)
    var mat_vapor := _mat("fumaca_passada",
        Color(0.35, 0.33, 0.32, 0.55)) if estado == "passada" \
        else _mat("vapor_cafe",
            Color(0.80, 0.87, 0.96, 0.78)) \
        if estado == "cafe_pronto" \
        else _mat("vapor_claro", Color(1, 1, 1, 0.62))
    for fumaca in conteudo["fumacas"]:
        (fumaca as MeshInstance3D).material_override = mat_vapor
        var s := 1.35 if estado == "passada" else 1.0
        (fumaca as MeshInstance3D).scale = \
            Vector3(1.15, 1.1, 1.15) \
            if estado == "cafe_pronto" \
            else Vector3(0.8, 1.5, 0.8) * s


## Recipientes de receita (K45 panela + C3 forma/tigela):
## tipo do item e o utensilio da receita. Panela cozinha
## no fogao/forno, forma so no forno, tigela nao vai ao
## fogo (monta e serve). O resto do fluxo e um so.
const RECIPIENTES_C3 := ["panela_guardada", "forma_guardada",
    "tigela_guardada"]
const MAX_INGREDIENTES := {"panela": 3, "forma": 5,
    "tigela": 3}

func _eh_recipiente(item: Dictionary) -> bool:
    return String(item.get("tipo", "")) in [
        "panela", "forma", "tigela"]


func _utensilio_de(recipiente_id: String) -> String:
    if not _itens.has(recipiente_id):
        return ""
    return String(_itens[recipiente_id]["tipo"])


## Ingredientes dentro do recipiente (ids reais/virtuais,
## ordem de entrada). Save antigo so tinha "comida_id".
func _conteudos_de(recipiente_id: String) -> Array:
    var recipiente: Dictionary = _itens.get(
        recipiente_id, {})
    if recipiente.is_empty():
        return []
    var lista: Array = recipiente.get("conteudos", [])
    if lista.is_empty() and String(recipiente.get(
            "comida_id", "")) != "":
        lista = [String(recipiente["comida_id"])]
        recipiente["conteudos"] = lista
    return lista


func _conteudos_panela() -> Array:
    return _conteudos_de("panela_guardada")


## Primeira comida de verdade dentro (virtual acucar/cafe
## nao tem estado/porcoes; quem cozinha e a comida real).
func _primeira_comida_de(recipiente_id: String) -> String:
    for comida_id in _conteudos_de(recipiente_id):
        if _itens.has(comida_id):
            return String(comida_id)
    var recipiente: Dictionary = _itens.get(
        recipiente_id, {})
    var comida_id := String(recipiente.get("comida_id", ""))
    return comida_id if _itens.has(comida_id) else ""


## "proteína + legumes" p/ prompt/aviso do recipiente.
func _nomes_conteudos_de(recipiente_id: String) -> String:
    var nomes: Array = []
    for comida_id in _conteudos_de(recipiente_id):
        nomes.append(_rotulo_ingrediente(String(comida_id)))
    return " + ".join(nomes)


func _nomes_conteudos() -> String:
    return _nomes_conteudos_de("panela_guardada")


# ---------- K45/C3: receitas + gesto da mao ----------

## Gesto one-shot da mao que age (pose_bracos via player);
## recusado (deitada/acao de corpo) nunca trava a operacao.
func _gesto(nome: StringName) -> void:
    if _jogador and _jogador.has_method("gesto_cozinha"):
        _jogador.gesto_cozinha(nome)


## Hoje e domingo no calendario do K8? Le a logica (dia
## salvo + semana_rotina), sem calendario paralelo; sem
## logica (menu/teste cru) = dia util.
func _eh_domingo() -> bool:
    var logica = _main.get("_logica") if _main else null
    if logica == null:
        return false
    var semana = logica.get("semana_rotina")
    if semana and semana.has_method("eh_domingo"):
        return bool(semana.eh_domingo(int(logica.get("dia"))))
    return false


## Id canonico do ingrediente (alias da geladeira/virtual).
func _canonico(id: String) -> String:
    return String(ALIAS_INGREDIENTE.get(id, id))


func _canonicos(ingredientes: Array) -> Array:
    var lista: Array = []
    for id in ingredientes:
        var canonico := _canonico(String(id))
        if canonico not in lista:
            lista.append(canonico)
    return lista


## Receita que os ingredientes dados ja completam (subset:
## extra nao quebra), a de mais ingredientes primeiro
## (panelada vence omelete/refogado contidos nela; bolo
## de chocolate vence o simples). Contexto opcional
## {utensilio, destino, variante, id} filtra o caminho:
## prompt da forma so nomeia receita de forma, o livro
## pede a variante pelo nome. Sem contexto, gated so
## aparece se for a unica leitura do conjunto (o prompt
## da cozinha passa utensilio, entao variante gated do
## mesmo utensilio perde pra canonica no empate).
## Bolo sem fermento: mesma receita, nome solado.
## {} = mistura da casa (falha suave, come igual).
func receita_de(ingredientes: Array,
        contexto: Dictionary = {}) -> Dictionary:
    var conjunto := _canonicos(ingredientes)
    var melhor: Dictionary = {}
    var melhor_pontos := -1
    for indice in RECEITAS.size():
        var receita: Dictionary = RECEITAS[indice]
        if contexto.has("utensilio") and String(
                receita.get("utensilio", "")) != String(
                contexto["utensilio"]):
            continue
        if contexto.has("destino") and String(
                receita.get("destino", "")) != String(
                contexto["destino"]):
            continue
        if contexto.has("variante") and String(
                receita.get("variante", "")) != String(
                contexto["variante"]):
            continue
        if contexto.has("id") and String(receita["id"]) \
                != String(contexto["id"]):
            continue
        var completa := true
        for pedido in receita["ingredientes"]:
            if pedido not in conjunto:
                completa = false
                break
        if not completa:
            continue
        # mais ingredientes vence; gated perde o empate
        # pra canonica; ordem da lista desempata o resto
        var pontos := int(receita["ingredientes"].size()) \
            * 1000 - indice
        if String(receita.get("gated", "")) != "" \
                and not contexto.has("variante") \
                and not contexto.has("id"):
            pontos -= 500
        if pontos > melhor_pontos:
            melhor_pontos = pontos
            melhor = receita
    if melhor.is_empty():
        return {}
    if String(melhor["id"]) in ["bolo_simples",
            "bolo_chocolate"] \
            and "fermento" not in conjunto:
        var solado := melhor.duplicate()
        solado["id"] = String(melhor["id"]) + "_solado"
        solado["nome"] = "bolo solado da mainha" \
            if String(melhor["id"]) == "bolo_simples" \
            else "bolo de chocolate solado"
        solado["solado"] = true
        return solado
    return melhor


## Todas as 42 p/ o livro de receitas (C4), na ordem.
func receitas_livro() -> Array:
    return RECEITAS


## Nome do prato p/ aviso/prompt: receita (nome de domingo
## so no domingo do K8) ou mistura da casa.
func nome_prato_de(ingredientes: Array,
        contexto: Dictionary = {}) -> String:
    var receita := receita_de(ingredientes, contexto)
    if receita.is_empty():
        return "mistura da casa"
    if bool(receita.get("domingo", false)) and _eh_domingo():
        return String(receita["nome_domingo"])
    return String(receita["nome"])


func _rotulo_ingrediente(id: String) -> String:
    var canonico := _canonico(id)
    if ROTULO_INGREDIENTE.has(canonico):
        return String(ROTULO_INGREDIENTE[canonico])
    return String(_itens[id]["rotulo"]) \
        if _itens.has(id) else id


## Dica curta do proximo passo da receita p/ prompt/aviso
## existente (sem tela nova): completa = "isso é X"; parcial
## = o que falta p/ virar receita; sem caminho = "" (livre).
## So sugere receita do utensilio do contexto (panela por
## padrao, como no K45) e nunca gated: prompt nao promete
## caminho que nao existe. Preferida/domingo primeiro no
## empate (ovo sozinho sugere omelete, como antes).
func dica_receita(ingredientes: Array,
        contexto: Dictionary = {}) -> String:
    if ingredientes.is_empty():
        return ""
    var ctx := contexto.duplicate()
    if not ctx.has("utensilio"):
        ctx["utensilio"] = "panela"
    var receita := receita_de(ingredientes, ctx)
    if not receita.is_empty():
        var texto := "isso é %s" % nome_prato_de(
            ingredientes, ctx)
        if bool(receita.get("preferida", false)):
            texto += " (a preferida dele)"
        elif bool(receita.get("domingo", false)) \
                and _eh_domingo():
            texto += " (janta de domingo)"
        elif bool(receita.get("solado", false)):
            texto += " (faltou fermento, come igual)"
        return texto
    var conjunto := _canonicos(ingredientes)
    var saidas: Array = []
    for indice in RECEITAS.size():
        var candidata: Dictionary = RECEITAS[indice]
        if String(candidata.get("utensilio", "")) != String(
                ctx["utensilio"]):
            continue
        if String(candidata.get("gated", "")) != "":
            continue
        var faltam: Array = []
        var tem_algum := false
        for pedido in candidata["ingredientes"]:
            if pedido in conjunto:
                tem_algum = true
            else:
                faltam.append(pedido)
        # so sugere se tudo que esta no recipiente cabe na
        # receita (ingrediente ou extra dela)
        var estranho := false
        for id in conjunto:
            if id not in candidata["ingredientes"] \
                    and id not in candidata.get(
                    "extras", []):
                estranho = true
        if tem_algum and not estranho \
                and faltam.size() <= 2:
            var nomes_falta: Array = []
            for id in faltam:
                nomes_falta.append(_rotulo_ingrediente(id))
            var prioridade := indice
            if bool(candidata.get("preferida", false)):
                prioridade = -2
            elif bool(candidata.get("domingo", false)):
                prioridade = -1
            saidas.append([faltam.size(), prioridade,
                "%s pede %s" % [String(candidata["nome"]),
                " + ".join(nomes_falta)]])
    saidas.sort_custom(func(a, b):
        return a[0] < b[0] or (a[0] == b[0]
            and a[1] < b[1]))
    var textos: Array = []
    for saida in saidas.slice(0, 2):
        textos.append(saida[2])
    return " ou ".join(textos)


## Nome p/ aviso do recipiente: prato nomeado se virou
## receita, senao os ingredientes (mistura le pelo conteudo).
func _nome_recipiente_prato(recipiente_id: String) -> String:
    var lista := _conteudos_de(recipiente_id)
    var ctx := {"utensilio": _utensilio_de(recipiente_id)}
    if receita_de(lista, ctx).is_empty():
        return _nomes_conteudos_de(recipiente_id)
    return nome_prato_de(lista, ctx).capitalize()


func _nome_panela() -> String:
    return _nome_recipiente_prato("panela_guardada")


## Todos os ingredientes do recipiente cozinham juntos:
## estado e tempo da primeira comida valem p/ as outras.
func _sincronizar_conteudos_de(recipiente_id: String) -> void:
    var primeira_id := _primeira_comida_de(recipiente_id)
    if primeira_id == "":
        return
    var primeira: Dictionary = _itens[primeira_id]
    for comida_id in _conteudos_de(recipiente_id):
        if _itens.has(comida_id):
            _itens[comida_id]["estado"] = primeira["estado"]
            _itens[comida_id]["tempo"] = primeira["tempo"]


func _sincronizar_conteudos() -> void:
    _sincronizar_conteudos_de("panela_guardada")


func _atualizar_conteudo_recipiente(
        recipiente_id: String) -> void:
    var recipiente: Dictionary = _itens.get(
        recipiente_id, {})
    if recipiente.is_empty() \
            or not (recipiente.get("conteudo") is Dictionary):
        return
    var comida_id := _primeira_comida_de(recipiente_id)
    if comida_id != "":
        var comida: Dictionary = _itens[comida_id]
        var estado: String = comida["estado"]
        if estado == "crua":
            # tigela sem fogo ja le pronta pra servir;
            # panela/forma crua le massa na espera
            estado = "pronta" \
                if recipiente["tipo"] == "tigela" \
                else "na_panela"
        _aplicar_conteudo(recipiente["conteudo"], estado,
            float(comida["porcoes"]) / 2.0)
    elif recipiente["suja"]:
        _aplicar_conteudo(recipiente["conteudo"], "suja")
    else:
        _aplicar_conteudo(recipiente["conteudo"], "vazia")


func _atualizar_conteudo_panela() -> void:
    _atualizar_conteudo_recipiente("panela_guardada")


## Correcao 2026-12-27 (Lukas: "nao consigo lavar os pratos
## que estavam no armario"): louca da rotina lavada sai da pia
## p/ o escorredor da bancada (mesmo destino dos utensilios da
## cozinha_interativa), volta a estado "limpo" de verdade (era
## "vazio" e ficava na pia) e dali da pra pegar e guardar no
## armario alto mirando a origem com a porta aberta.
func marcar_lavado(id: String) -> bool:
    if not _itens.has(id) or _carregando == id:
        return false
    var item: Dictionary = _itens[id]
    if item["local"] != "pia":
        return false
    if _eh_recipiente(item):
        item["suja"] = false
        _atualizar_conteudo_recipiente(id)
    else:
        item["estado"] = "limpo"
        item["progresso"] = 0.0
        if item["tipo"] == "prato":
            item["receita"] = ""  # K45: prato limpo sem prato
            item["prato_nome"] = ""
            _atualizar_conteudo_prato(id)
        if item["tipo"] in ["copo", "xicara"]:
            # lavar zera cafe/suco (po/pronto/sujeira)
            item["cafe"] = ""
            item["tempo_cafe"] = 0.0
            item["suco"] = false
            _atualizar_conteudo_copo(id)
    var no: Node3D = item["no"]
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
    # escorredor ao lado da cuba, um lugar por peca p/ nao
    # empilhar tudo no mesmo ponto
    var lugares := {
        "prato_mae": Vector3(2.08, 0.97, -5.66),
        "prato_filho": Vector3(2.08, 0.97, -5.44),
        "copo_mae": Vector3(2.36, 0.97, -5.66),
        "copo_filho": Vector3(2.36, 0.97, -5.44),
        "xicara_mae": Vector3(2.50, 0.97, -5.66),
        "xicara_filho": Vector3(2.50, 0.97, -5.44),
        "talher_mae": Vector3(2.62, 0.97, -5.66),
        "talher_filho": Vector3(2.62, 0.97, -5.44),
        "panela_guardada": Vector3(2.80, 0.97, -5.50),  # fora do trio do cafe
        "forma_guardada": Vector3(2.80, 0.97, -5.72),
        "tigela_guardada": Vector3(2.62, 0.97, -5.30),
    }
    no.global_position = lugares.get(id,
        Vector3(2.30, 0.97, -5.55))
    no.rotation = Vector3.ZERO
    no.visible = true
    item["local"] = "bancada"
    (item["forma"] as CollisionShape3D).disabled = false
    _overlay(no, null)
    return true


func _atualizar_conteudo_prato(id: String) -> void:
    var prato: Dictionary = _itens[id]
    var estado: String = prato["estado"]
    if estado == "sujo":
        # sem circulo: prato marrom, conteudo escondido
        _aplicar_conteudo(prato["conteudo"], "limpo")
        _pintar_louca_suja(prato, true)
    elif estado == "limpo":
        _pintar_louca_suja(prato, false)
        _aplicar_conteudo(prato["conteudo"], "limpo")
    else:  # servido pronta/passada, encolhendo ao comer
        _pintar_louca_suja(prato, false)
        _aplicar_conteudo(prato["conteudo"], estado,
            1.0 - float(prato["progresso"]))


# ---------- consultas p/ main/testes ----------

## RIDs dos corpos da rotina: conteudo de movel nao bloqueia
## a linha de visao do fantasma de posicionar movel.
func rids_corpos() -> Array:
    var rids: Array = []
    for id in _itens:
        var corpo: StaticBody3D = _itens[id].get("corpo")
        if corpo:
            rids.append(corpo.get_rid())
    return rids


func fantasma_valido() -> bool:
    return _fantasma_valido


func fantasma_local() -> String:
    return _fantasma_local


## Progresso de comer (0..1) do prato da mae/filho; levantar
## no meio mantem (C9).
func progresso_comer(quem: String) -> float:
    var id := "prato_" + quem
    return float(_itens[id]["progresso"]) \
        if _itens.has(id) else 0.0


func carregando() -> String:
    return _carregando


func ultimo_motivo() -> String:
    if _carregando != "" and not _fantasma_valido \
            and _fantasma_motivo != "":
        return _fantasma_motivo
    return _ultimo_motivo


func tem_item(id: String) -> bool:
    return _itens.has(id)


func item(id: String) -> Dictionary:
    return _itens.get(id, {})


func local_item(id: String) -> String:
    return _itens[id]["local"] if _itens.has(id) else ""


func estado_item(id: String) -> String:
    if not _itens.has(id):
        return ""
    var item: Dictionary = _itens[id]
    if _eh_recipiente(item):
        # o estado do recipiente e o da comida dentro dele
        var comida_id := _primeira_comida_de(id)
        if comida_id != "":
            if item["tipo"] == "tigela":
                return "pronta"  # sem fogo: montou, serve
            return _itens[comida_id]["estado"]
        return "suja" if item["suja"] else "vazia"
    return item["estado"]


func destino_comida(id: String) -> String:
    return DESTINOS.get(id, "")


func ids_comida() -> Array:
    return DESTINOS.keys()


func tigela_gato_cheia() -> bool:
    return _main._fase_a.tigela_gato_cheia()


func gato_quer_comer() -> bool:
    return _main._gato != null \
        and bool(_main._gato.get("quer_comer"))


func esta_cozinhando() -> bool:
    return not _recipientes_no_calor().is_empty()


## Correcao Fase D: fechar o dia com comida no calor nao
## apaga nem congela o cozimento -- a noite passa e a comida
## passa do ponto (custo legivel, ainda servivel). Cafe na
## xicara NAO passa do ponto nem vira divida: po_acucar/
## pronto esperam no micro/bancada (regra do Ajuste 4).
func encerrar_cozimento_noite() -> void:
    for recipiente in _recipientes_no_calor():
        var comida := _comida_do_recipiente(recipiente)
        if comida.is_empty():
            continue
        if comida["estado"] in ["crua", "cozinhando"]:
            comida["estado"] = "passada"
            comida["tempo"] = 9999.0
            if recipiente in RECIPIENTES_C3:
                _sincronizar_conteudos_de(recipiente)
    _som_cozinhando = false
    _som_micro = false
    Audio.microondas_funcionando(false)
    if _boca_glow:
        _boca_glow.visible = false
    if _forno_glow:
        _forno_glow.visible = false
    if _micro_glow:
        _micro_glow.visible = false
    _atualizar_conteudo_panela()
    _atualizar_conteudo_recipiente("forma_guardada")


## Correcao C1: cadeira do filho reservada com prato servido
## (na mesa, na mao ou na bancada) ou filho chamado/a
## caminho. Visita e ronda nao sentam nela; so ele, pra comer.
func cadeira_filho_reservada() -> bool:
    if _itens.has("prato_filho") \
            and _itens["prato_filho"]["estado"] \
            in ["pronta", "passada"]:
        return true
    var filho = _main._filho
    return filho != null and filho.has_method("assento_alvo") \
        and filho.assento_alvo() == CADEIRA_FILHO


## Prato servido de verdade pra comer: na mesa colocada,
## perto da cadeira do dono colocada (Correcao C1: nao come
## longe nem com mesa invisivel/devolvida).
func _prato_perto_da_cadeira(prato_id: String) -> bool:
    if not _itens.has(prato_id):
        return false
    var prato: Dictionary = _itens[prato_id]
    if prato["local"] != "mesa" \
            or not _main._pecas["mesa_jantar"]["colocada"]:
        return false
    var cadeira_id := CADEIRA_MAE if prato["dono"] == "mae" \
        else CADEIRA_FILHO
    if not _main._pecas[cadeira_id]["colocada"]:
        return false
    var pos_prato: Vector3 = (prato["no"] as Node3D) \
        .global_position
    var pos_cadeira: Vector3 = (_main._pecas[cadeira_id]["no"]
        as Node3D).global_position
    return Vector2(pos_prato.x, pos_prato.z).distance_to(
        Vector2(pos_cadeira.x, pos_cadeira.z)) <= 0.80


func _prato_servido_valido(prato_id: String) -> bool:
    return _itens.has(prato_id) \
        and _itens[prato_id]["estado"] in ["pronta", "passada"] \
        and _prato_perto_da_cadeira(prato_id)


## Fechamento B/C: a cadeira do filho esta alcancavel AGORA
## (mesma lista que sentar_em consulta)? Mae parada na
## aproximacao, gato em cima ou movel bloqueando tiram a
## cadeira da lista e sentar_em recusa -- o prompt/aviso nao
## pode prometer "vem sentar" nesse instante.
func _cadeira_filho_alcancavel() -> bool:
    if _main == null \
            or not _main.has_method("assentos_para_filho"):
        return false
    for opcao in _main.assentos_para_filho(true):
        if String(opcao["id"]) == CADEIRA_FILHO:
            return true
    return false


## Correcao C3: peca em uso pela rotina nao move/devolve
## (recusar com aviso; item que acompanha a peca -- comida
## na geladeira, louca limpa na mesa ao mover -- pode).
## "" = pode.
func motivo_peca_em_uso(id: String, devolver: bool) -> String:
    match id:
        "microondas":
            for comida_id in _itens:
                var item: Dictionary = _itens[comida_id]
                if item["tipo"] in ["comida", "copo",
                        "xicara"] \
                        and item["local"] == "microondas":
                    return "micro-ondas em uso com %s dentro — " \
                        % item["rotulo"] \
                        + "tire de dentro antes"
        "mesa_jantar":
            for prato_id in ["prato_mae", "prato_filho"]:
                if _itens.has(prato_id) \
                        and _itens[prato_id]["estado"] \
                        in ["pronta", "passada"] \
                        and _itens[prato_id]["local"] == "mesa":
                    return "prato servido na mesa — " \
                        + "comam ou tire o prato antes"
            if _main._filho.has_method("assento_alvo") \
                    and _main._filho.assento_alvo() \
                    == CADEIRA_FILHO:
                return "o filho está a caminho da cadeira dele"
            if _main._sentado_em in [CADEIRA_MAE, CADEIRA_FILHO]:
                return "ela está sentada na mesa"
            if devolver:
                for item_id in _itens:
                    if _itens[item_id]["local"] == "mesa":
                        return "tem %s na mesa — tire a louça/" \
                            % _itens[item_id]["rotulo"] \
                            + "comida antes de devolver"
        CADEIRA_MAE, CADEIRA_FILHO:
            var prato_id := "prato_mae" if id == CADEIRA_MAE \
                else "prato_filho"
            if _itens.has(prato_id) \
                    and _itens[prato_id]["estado"] \
                    in ["pronta", "passada"] \
                    and _itens[prato_id]["local"] == "mesa":
                return "prato servido esperando nessa cadeira"
    return ""


## K46: estado 0 = ciano (so olhando), 1 = verde do
## fantasma (E pega), 2 = vermelho (nao pega agora).
## Mesmo overlay/material do fantasma, nenhum no novo.
func destacar(id: String, ligado: bool,
        estado: int = 0) -> void:
    if not _itens.has(id):
        return
    var mat: Material = _mat_destaque
    if estado == 1:
        mat = _mat_ok
    elif estado == 2:
        mat = _mat_ruim
    _overlay(_itens[id]["no"], mat if ligado else null)


## K46: candidatos do snap de mira (pegar): item pousado,
## visivel e fora da mao. O main decide cone/oclusao/alcance.
func alvos_snap() -> Array:
    var lista: Array = []
    for id in _itens:
        var item: Dictionary = _itens[id]
        var no: Node3D = item["no"]
        if id == _carregando or item["local"] == "mao" \
                or not no.is_visible_in_tree():
            continue
        lista.append({"mirada": "rotina:" + id, "no": no,
            "raio": float(item["raio"]),
            "altura": float(item["altura"])})
    return lista


func _overlay(raiz: Node, mat: Material) -> void:
    var pilha: Array = [raiz]
    while not pilha.is_empty():
        var no: Node = pilha.pop_back()
        if no is MeshInstance3D:
            (no as MeshInstance3D).material_overlay = mat
        pilha.append_array(no.get_children())


## A mira pode atravessar estes bloqueios p/ chegar no item?
## Ajuste 2: so atravessa a casca/folha ABERTA do proprio
## compartimento do item. Folha fechada na frente bloqueia
## (antes qualquer cozinha_id era ignorado e _alguma_aberta
## liberava o item atras da folha fechada vizinha); armario
## de duas folhas e por lado: a folha do lado do item tem
## que estar aberta. Mirar a folha aberta em si nem chega
## aqui: a folha vence a mira no main (_atualizar_mira).
func mira_acessivel(id: String, bloqueios: Array) -> bool:
    if id in ["pote_racao", "tigela_gato"]:
        return bloqueios.is_empty()
    if not _itens.has(id):
        return false
    # pilha do armario alto: so o prato do TOPO e miravel;
    # o de baixo espera o de cima sair (prompt dizia prato
    # do filho e o E pegava o da mae, C6 mesa posta)
    if _prato_sob_pilha(id):
        return false
    var local: String = _itens[id]["local"]
    if local in ["geladeira", "freezer"]:
        var porta := PORTA_FREEZER if local == "freezer" \
            else PORTA_GELADEIRA
        if not _main._cozinha.esta_aberto(porta):
            return false
    elif local == "armario_baixo":
        if not _folha_do_lado_aberta(PORTAS_BAIXO,
                CENTRO_X_BAIXO, _x_item(id)):
            return false
    elif local == "armario_alto":
        if not _folha_do_lado_aberta(PORTAS_ALTO,
                CENTRO_X_ALTO, _x_item(id)):
            return false
    elif local == "forno":
        if not _main._cozinha.esta_aberto(PORTA_FORNO):
            return false
    elif local == "microondas":
        if not _main._cozinha.esta_aberto(PORTA_MICRO):
            return false
    elif not bloqueios.is_empty():
        return false
    for bloqueio in bloqueios:
        var corpo: Object = bloqueio
        if corpo.has_meta("peca_id"):
            # casca so e atravessavel se for a do aparelho
            # onde o item esta (geladeira/freezer, micro)
            var peca: String = corpo.get_meta("peca_id")
            if (peca == "geladeira" and local in
                    ["geladeira", "freezer"]) \
                    or (peca == "microondas"
                        and local == "microondas"):
                continue
            return false
        if corpo.has_meta("cozinha_id"):
            var folha: String = corpo.get_meta("cozinha_id")
            if _folha_do_compartimento(local, folha) \
                    and _main._cozinha.esta_aberto(folha):
                continue
            return false
        if corpo.has_meta("rotina_id"):
            # prato de baixo da pilha na frente do raio nao
            # bloqueia o do topo (ele nem e miravel, acima)
            var outro: String = corpo.get_meta("rotina_id")
            if _itens.has(outro) \
                    and _itens[outro]["tipo"] == "prato" \
                    and _itens[id]["tipo"] == "prato" \
                    and _itens[outro]["local"] == "armario_alto" \
                    and local == "armario_alto":
                continue
            return false
        if not corpo.has_meta("utensilio_id") \
                and not corpo.has_meta("casa_id") \
                and not corpo.has_meta("objeto_id") \
                and not corpo.has_meta("rotina_id") \
                and not corpo.has_meta("fixo_nome") \
                and not corpo.has_meta("porta_id") \
                and not corpo.has_meta("interruptor_comodo") \
                and not corpo.has_meta("papel"):
            continue  # caixa fixa da bancada/parede do modulo
        return false
    return true


## Prato no armario alto com outro prato empilhado acima
## (mesmo x/z, y maior): o de baixo nao e miravel ainda.
func _prato_sob_pilha(id: String) -> bool:
    var item: Dictionary = _itens[id]
    if item["tipo"] != "prato" \
            or item["local"] != "armario_alto":
        return false
    var pos: Vector3 = (item["no"] as Node3D).global_position
    for outro_id in _itens:
        if outro_id == id:
            continue
        var outro: Dictionary = _itens[outro_id]
        if outro["tipo"] != "prato" \
                or outro["local"] != "armario_alto":
            continue
        var pos_outro: Vector3 = (outro["no"] as Node3D) \
            .global_position
        if pos_outro.y > pos.y + 0.01 \
                and Vector2(pos_outro.x - pos.x,
                    pos_outro.z - pos.z).length() < 0.05:
            return true
    return false


func _x_item(id: String) -> float:
    return (_itens[id]["no"] as Node3D).global_position.x


## A folha do lado (esquerda/direita do centro do modulo)
## onde o item/origem esta, esta aberta?
func _folha_do_lado_aberta(portas: Array, centro_x: float,
        x: float) -> bool:
    var porta: String = portas[0] if x < centro_x else portas[1]
    return _main._cozinha.esta_aberto(porta)


## Esta folha e a do compartimento onde o item mora?
func _folha_do_compartimento(local: String,
        folha: String) -> bool:
    match local:
        "geladeira", "freezer":
            return folha.begins_with("geladeira:")
        "microondas":
            return folha.begins_with("microondas:")
        "forno":
            return folha == PORTA_FORNO
        "armario_baixo":
            return folha in PORTAS_BAIXO
        "armario_alto":
            return folha in PORTAS_ALTO
    return false


# ---------- prompts ----------

func _nome_estado_comida(comida: Dictionary) -> String:
    match comida["estado"]:
        "crua":
            return "crua"
        "cozinhando":
            return "cozinhando"
        "pronta":
            return "pronta"
        "passada":
            return "passou do ponto"
        "vazia":
            return "vazia"
    return comida["estado"]


func _prompt_tigela_cheia() -> String:
    # Correcao C5: nao promete vinda se o gato esta bloqueado
    var gato = _main._gato
    if gato and gato.comendo:
        return "Tigela do gato cheia — ele está comendo"
    if gato and gato.comer_esperando_porta:
        return "Tigela do gato cheia — porta fechada no " \
            + "caminho dele; ele volta quando abrir"
    return "Tigela do gato cheia — ele vem comer"

func prompt_item(id: String) -> String:
    if id == "pote_racao":
        return _prompt_tigela_cheia() \
            if tigela_gato_cheia() else \
            "E — pegar ração do pote (encher a tigela do gato)"
    if id == "tigela_gato":
        return _prompt_tigela_cheia() \
            if tigela_gato_cheia() else \
            "Tigela do gato vazia — pegue ração no pote ao lado"
    if not _itens.has(id):
        return ""
    var item: Dictionary = _itens[id]
    if item["tipo"] == "ingrediente_cafe":
        # K44: E pega o ingrediente; o parenteses ensina o
        # proximo passo da ordem (xicara pousada primeiro)
        if id == "caixa_cafe":
            if _recipiente_cafe_pousado("") != "":
                return "E — pegar a caixa de café " \
                    + "(pôr na xícara pousada)"
            if _recipiente_cafe_pousado("po") != "":
                return "E — pegar a caixa de café (já tem " \
                    + "café na xícara — falta o açúcar)"
            return "E — pegar a caixa de café (xícara " \
                + "limpa do armário alto, pousada na bancada)"
        if _recipiente_cafe_pousado("po") != "":
            return "E — pegar o pote de açúcar (pôr na " \
                + "xícara — obrigatório)"
        if _recipiente_cafe_pousado("") != "":
            return "E — pegar o pote de açúcar (primeiro " \
                + "o café na xícara)"
        return "E — pegar o pote de açúcar (xícara limpa " \
            + "do armário alto → café primeiro)"
    if item["tipo"] in ["xicara", "copo"] \
            and cafe_do_copo(id) != "":
        var rotulos_cafe := {"po": "com café (falta o açúcar: pegue o pote)",
            "po_acucar": "com café e açúcar (vai pro micro-ondas)",
            "pronto": "com café pronto — pegue e beba (E/T)"}
        return "E — pegar %s %s" % [item["rotulo"],
            rotulos_cafe[cafe_do_copo(id)]]
    if item["tipo"] == "xicara" and item["estado"] == "limpo" \
            and item["local"] in ["bancada", "mesa"]:
        return "E — pegar %s · pra café, pegue a caixa e " \
            % item["rotulo"] + "ponha nela"
    if item["tipo"] == "copo" \
            and bool(item.get("suco", false)):
        return "E — pegar %s com suco — beba (E de novo)" \
            % item["rotulo"]
    match item["tipo"]:
        "comida":
            var destino: String = item["destino"]
            if item["local"] == "microondas" \
                    or item["estado"] in ["pronta", "passada"]:
                return "E — pegar %s (%s, %d porções — sirva nos pratos)" % [
                    item["rotulo"], _nome_estado_comida(item),
                    int(item["porcoes"])]
            if id == "suco":
                return "E — pegar garrafa de suco " \
                    + "(sirva num copo limpo: E mirando o copo)"
            # K45/C3: ingrediente de receita ensina a saida
            # no prompt de pegar (sem tela de receita nova);
            # dica do recipiente que ja tem conteudo, senao
            # do caminho principal do ingrediente
            var dica_pegar := ""
            for recipiente_id in RECIPIENTES_C3:
                var conteudos := _conteudos_de(
                    recipiente_id)
                if not conteudos.is_empty() \
                        and id not in conteudos:
                    dica_pegar = dica_receita(
                        conteudos + [id],
                        {"utensilio": _utensilio_de(
                            recipiente_id)})
                    if dica_pegar != "":
                        break
            if dica_pegar == "":
                var utensilio_dica := "forma" \
                    if destino == "forno" else "panela" \
                    if destino == "fogao" else "tigela"
                dica_pegar = dica_receita([id],
                    {"utensilio": utensilio_dica})
            if destino == "nenhum":
                return "E — pegar %s (%s)" % [item["rotulo"],
                    dica_pegar if dica_pegar != ""
                    else "direto da geladeira"]
            return "E — pegar %s (vai pro %s%s)" % [
                item["rotulo"], NOME_DESTINO[destino],
                " · " + dica_pegar if dica_pegar != ""
                else ""]
        "panela", "forma", "tigela":
            var comida_id := _primeira_comida_de(id)
            var nome_recipiente: String = item["rotulo"]
            if comida_id != "":
                var comida: Dictionary = _itens[comida_id]
                var ctx := {"utensilio": item["tipo"]}
                var dica_recipiente := dica_receita(
                    _conteudos_de(id), ctx)
                var estado_texto := "pronta pra servir" \
                    if item["tipo"] == "tigela" \
                    else _nome_estado_comida(comida)
                var texto := "E — pegar %s com %s (%s%s)" % [
                    nome_recipiente,
                    _nomes_conteudos_de(id), estado_texto,
                    " · " + dica_recipiente
                    if dica_recipiente != "" else ""]
                var lista := _conteudos_de(id)
                if item["tipo"] == "tigela" \
                        or (comida["estado"] == "crua" \
                        and float(comida["tempo"]) <= 0.0):
                    # F tira de volta: panela ja ligada no
                    # main; forma/tigela esperam o gancho
                    # documentado no relatorio da Lista 6
                    if item["tipo"] == "panela":
                        texto += " · F tira %s de volta" \
                            % _rotulo_ingrediente(String(
                                lista[lista.size() - 1])) \
                            if lista.size() > 1 else \
                            " · F tira a comida de volta"
                    elif item["tipo"] == "forma":
                        texto += " · leve ao forno"
                    else:
                        texto += " · sirva nos pratos da mesa"
                elif comida["estado"] in ["pronta", "passada"]:
                    var tem_prato := false
                    for prato_id in ["prato_mae", "prato_filho"]:
                        if _itens.has(prato_id) \
                                and _itens[prato_id]["local"] \
                                == "mesa" \
                                and _itens[prato_id]["estado"] \
                                in ["limpo", "vazio"]:
                            tem_prato = true
                    texto += " · sirva nos pratos da mesa" \
                        if tem_prato else \
                        " · ponha pratos limpos na mesa pra servir"
                    if comida["estado"] == "passada":
                        texto += " · ou jogue fora na lixeira"
                return texto
            if item["suja"] and item["local"] == "pia":
                return "E — pegar %s suja da pia · " \
                    % nome_recipiente \
                    + "T perto da pia lava"
            if item["suja"]:
                return "E — pegar %s suja (lave na pia: " \
                    % nome_recipiente \
                    + "E mirando a pia com ela na mão)"
            if item["local"] in ["armario_baixo",
                    "armario_alto"]:
                return "E — pegar a %s do armário" \
                    % nome_recipiente
            return "E — pegar %s vazia" % nome_recipiente
        "prato":
            if item["local"] == "pia":
                return "E — pegar %s da pia · T perto da pia lava" \
                    % item["rotulo"]
            if item["estado"] == "sujo":
                return "E — pegar %s sujo (leve pra pia)" \
                    % item["rotulo"]
            if item["estado"] in ["pronta", "passada"]:
                var quem := ""
                if item["dono"] == "mae":
                    quem = "sente na cadeira dela pra comer" \
                        if _prato_perto_da_cadeira(id) else \
                        "longe da cadeira dela — aproxime o prato"
                elif _main._filho.esta_dormindo() \
                        or _main._filho.fase_dormir() != "":
                    quem = "o filho está dormindo — ele come " \
                        + "quando acordar"
                elif not _prato_perto_da_cadeira(id):
                    quem = "longe da cadeira dele — aproxime " \
                        + "o prato pra ele vir"
                elif _main._filho.sentado_em == CADEIRA_FILHO:
                    quem = "o filho está comendo"
                elif _main._filho.has_method("assento_alvo") \
                        and _main._filho.assento_alvo() \
                        == CADEIRA_FILHO:
                    quem = "o filho está vindo sentar"
                elif _cadeira_filho_alcancavel():
                    quem = "o filho vem sentar pra comer"
                else:
                    quem = "a cadeira dele está bloqueada " \
                        + "agora — libera a aproximação " \
                        + "(afasta ela/o gato) pra ele vir"
                return "E — pegar %s servido: %s (%s) · %s" % [
                    item["rotulo"],
                    String(item.get("prato_nome", "comida")),
                    item["estado"], quem]
            return "E — pegar %s" % item["rotulo"]
        "talher":
            if item["local"] == "pia":
                return "E — pegar %s da pia · T perto da pia lava" \
                    % item["rotulo"]
            if item["estado"] == "sujo":
                return "E — pegar %s sujos (leve pra pia)" \
                    % item["rotulo"]
            return "E — pegar %s" % item["rotulo"]
        _:
            if item["local"] == "pia":
                return "E — pegar %s da pia · T perto da pia lava" \
                    % item["rotulo"]
            return "E — pegar %s" % item["rotulo"]


func prompt_carregando(mirada: String) -> String:
    if _carregando == "":
        return ""
    var item: Dictionary = _itens[_carregando]
    var alvo := mirada.trim_prefix("rotina:")
    if mirada.begins_with("rotina:") and _itens.has(alvo):
        # Correcao C5: so promete o que o E vai fazer; se
        # recusa, o prompt diz o motivo em vez da acao
        if _itens[alvo]["tipo"] == "ingrediente_cafe" \
                and alvo != _carregando:
            # K44: gesto antigo (recipiente na mao mirando
            # a caixa/pote) recusa ensinando a ordem nova
            return _motivo_ingrediente(alvo)
        if item["tipo"] == "ingrediente_cafe" \
                and _itens[alvo]["tipo"] in ["xicara", "copo"]:
            var motivo_despejar := _motivo_despejar(alvo)
            if motivo_despejar != "":
                return motivo_despejar
            return "E — pôr café na xícara" \
                if _carregando == "caixa_cafe" else \
                "E — pôr açúcar na xícara (obrigatório)"
        if _carregando == "suco" \
                and _itens[alvo]["tipo"] in ["copo", "xicara"]:
            var motivo_suco := _motivo_servir_suco(alvo)
            return "E — servir suco no %s" \
                % _itens[alvo]["rotulo"] \
                if motivo_suco == "" else motivo_suco
        if alvo == "suco" and item["tipo"] == "copo":
            var motivo_suco2 := _motivo_servir_suco(
                _carregando)
            return "E — servir suco no copo da mão" \
                if motivo_suco2 == "" else motivo_suco2
        if _eh_recipiente(_itens[alvo]) \
                and (item["tipo"] == "comida" \
                or _carregando == "pote_acucar"):
            var motivo_recipiente := \
                _motivo_colocar_no_recipiente(
                    _carregando, alvo)
            if motivo_recipiente != "":
                return motivo_recipiente
            # K45/C3: prompt diz o que o recipiente vira
            # com este ingrediente (receita) ou o que falta
            var dica_mao := dica_receita(
                _conteudos_de(alvo) + [_carregando],
                {"utensilio": _utensilio_de(alvo)})
            var sufixo_mao := " · %s" % dica_mao \
                if dica_mao != "" else ""
            var nome_alvo: String = _itens[alvo]["rotulo"]
            return ("E — adicionar %s à %s (já tem %s)%s"
                % [item["rotulo"], nome_alvo,
                    _nomes_conteudos_de(alvo), sufixo_mao]) \
                if not _conteudos_de(alvo).is_empty() else \
                "E — colocar %s dentro da %s%s" % [
                    item["rotulo"], nome_alvo, sufixo_mao]
        if _itens[alvo]["tipo"] == "prato" \
                and (_eh_recipiente(item) \
                or item["tipo"] == "comida"):
            var motivo_servir := _motivo_servir(alvo)
            if motivo_servir != "":
                return motivo_servir
            return "E — servir %s no %s" % [
                nome_prato_de(_conteudos_de(_carregando),
                    {"utensilio": item["tipo"]})
                if _eh_recipiente(item)
                else item["rotulo"],
                _itens[alvo]["rotulo"]]
    if copo_pronto_na_mao():
        return "E/T — beber o café pronto · F guarda a " \
            + "%s no armário" % _nome_recipiente(item)
    if suco_na_mao():
        return "E — beber o suco · F guarda o copo " \
            + "no armário"
    # guia do proximo passo do cafe junto do fantasma
    # (curto: guia + carregando cabem na tela de 1280)
    var guia_cafe := ""
    if _carregando == "suco":
        guia_cafe = "Garrafa de suco — E mirando um copo " \
            + "limpo serve · "
    elif item["tipo"] == "copo" \
            and item["estado"] == "limpo" \
            and cafe_do_copo(_carregando) == "":
        guia_cafe = "Copo limpo — água (T na pia) ou suco " \
            + "da geladeira · café é na xícara · "
    elif item["tipo"] in ["ingrediente_cafe", "xicara",
            "copo"]:
        guia_cafe = passo_cafe() + " · "
    elif _descartavel_passada(item):
        guia_cafe = "Passou do ponto — sirva assim mesmo " \
            + "ou E mirando a lixeira da cozinha joga fora · "
    elif item["tipo"] == "comida":
        # K45/C3: ingrediente na mao lembra a receita
        # (recipiente pousado recebe com E mirando ele)
        var dica_guia := ""
        for recipiente_id in RECIPIENTES_C3:
            var conteudos := _conteudos_de(recipiente_id)
            if _carregando in conteudos:
                continue
            dica_guia = dica_receita(
                conteudos + [_carregando],
                {"utensilio": _utensilio_de(
                    recipiente_id)})
            if dica_guia != "":
                break
        if dica_guia != "":
            guia_cafe = "%s na mão — %s · " % [
                String(item["rotulo"]).capitalize(),
                dica_guia]
    if _fantasma_local == "lixeira" and _fantasma_valido:
        return "E — jogar a comida passada fora na lixeira"
    if _eh_recipiente(item) and item["suja"] \
            and _fantasma_local == "pia" and _fantasma_valido:
        return "E — lavar a %s suja na pia" % item["rotulo"]
    if item["tipo"] in ["prato", "copo", "xicara", "talher"] \
            and _fantasma_local == "pia" and _fantasma_valido:
        return "E — pôr %s na pia · depois T perto da pia lava" \
            % item["rotulo"]
    if _fantasma_valido:
        var onde := {"bancada": "na bancada", "mesa": "na mesa",
            "fogao": "na boca do fogão", "forno": "no forno",
            "microondas": "no micro-ondas", "pia": "na pia",
            "geladeira": "de volta na geladeira",
            "freezer": "de volta no freezer",
            "armario_baixo": "de volta no armário",
            "armario_alto": "de volta no armário",
            "tigela_gato": "na tigela do gato"}
        return guia_cafe + "Carregando: %s · verde = cabe %s · E coloca · R/Q gira · F devolve" % [
            item["rotulo"], onde.get(_fantasma_local, "")]
    return guia_cafe + "Carregando: %s · %s · R/Q gira · F devolve" % [
        item["rotulo"],
        _fantasma_motivo if _fantasma_motivo != ""
        else "vermelho = não cabe"]


## Prompt da mae sentada na cadeira da mesa (C9).
func prompt_sentada(cadeira_id: String) -> String:
    if cadeira_id != CADEIRA_MAE or not _itens.has("prato_mae"):
        return ""
    var prato: Dictionary = _itens["prato_mae"]
    if prato["estado"] in ["pronta", "passada"] \
            and prato["local"] == "mesa":
        if not _prato_perto_da_cadeira("prato_mae"):
            return "Prato servido longe da cadeira — " \
                + "E levanta e aproxima o prato"
        return "Comendo (%s)… E levanta — dá pra terminar depois" \
            % prato["estado"]
    if prato["estado"] == "sujo":
        return "Terminou de comer — E levanta · prato sujo vai pra pia"
    return ""


# ---------- pegar / colocar / devolver ----------

func interagir(id: String) -> bool:
    _ultimo_motivo = ""
    if id == "pote_racao":
        if tigela_gato_cheia():
            _ultimo_motivo = "A tigela do gato já está cheia"
            return false
        return pegar("racao")
    if id == "tigela_gato":
        _ultimo_motivo = _prompt_tigela_cheia() \
            if tigela_gato_cheia() else \
            "Tigela vazia — pegue a ração no pote ao lado"
        return false
    # K44: caixa de cafe/pote de acucar pegam como qualquer
    # item (o ingrediente vai ate a xicara pousada)
    return pegar(id)


func pegar(id: String) -> bool:
    if _carregando != "" or not _itens.has(id):
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        _ultimo_motivo = "Mãos ocupadas com %s — pouse ou " \
            % _main._item_na_mao() + "devolva (F) primeiro"
        return false
    var item: Dictionary = _itens[id]
    if item["local"] in ["panela", "forma", "tigela"]:
        return false  # comida no recipiente: F tira de volta
    if item["local"] == "consumida":
        return false  # ja foi comida (Fase E: item escondido)
    var local_origem := String(item["local"])
    var no: Node3D = item["no"]
    var global := no.global_transform
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
        no.global_transform = global
    no.visible = true
    _carregando = id
    _yaw_item = no.rotation.y
    (item["forma"] as CollisionShape3D).disabled = true
    _overlay(no, null)
    item["local"] = "mao"
    Audio.efeito("selecionar_moveis", -3.0, true)
    item_pego.emit(id)
    # louca do armario alto: braco levantado p/ prateleira
    # (substitui o agachar do pegar_objetos que o sinal toca)
    if local_origem == "armario_alto" and _jogador \
            and _jogador.has_method("alcancar_alto"):
        _jogador.alcancar_alto()
    atualizar_fantasma()
    return true


func girar(delta_yaw: float) -> void:
    _yaw_item += delta_yaw


## E com item na mao: servir, por na panela ou colocar no
## fantasma. Recusa guarda o motivo p/ o aviso do main.
func interagir_carregando(mirada: String) -> bool:
    _ultimo_motivo = ""
    if _carregando == "":
        return false
    var item: Dictionary = _itens[_carregando]
    # suco na mao: E bebe (igual cafe pronto, nao pousa;
    # F guarda o copo). Servir pro filho e com a garrafa
    # mirando o copo dele pousado na mesa.
    if suco_na_mao():
        return beber_suco()
    var alvo := mirada.trim_prefix("rotina:")
    if mirada.begins_with("rotina:") and _itens.has(alvo):
        if _itens[alvo]["tipo"] == "ingrediente_cafe" \
                and alvo != _carregando:
            # K44: gesto antigo nao aplica; ensina a ordem
            _ultimo_motivo = _motivo_ingrediente(alvo)
            return false
        if item["tipo"] == "ingrediente_cafe" \
                and _itens[alvo]["tipo"] in ["xicara", "copo"]:
            return _aplicar_ingrediente(alvo)
        if _carregando == "suco" \
                and _itens[alvo]["tipo"] in ["copo", "xicara"]:
            return _servir_suco(alvo)
        if alvo == "suco" and item["tipo"] == "copo":
            return _servir_suco(_carregando)
        if _eh_recipiente(_itens[alvo]) \
                and (item["tipo"] == "comida" \
                or _carregando == "pote_acucar"):
            return _colocar_no_recipiente(
                _carregando, alvo)
        if _itens[alvo]["tipo"] == "prato" \
                and (_eh_recipiente(item) \
                or item["tipo"] == "comida"):
            return _servir(alvo)
    atualizar_fantasma()
    if not _fantasma_valido:
        _ultimo_motivo = _fantasma_motivo \
            if _fantasma_motivo != "" \
            else "Aqui não cabe — procure um lugar verde"
        return false
    if _eh_recipiente(item) and item["suja"] \
            and _fantasma_local == "pia":
        # Correcao C4 (decisao registrada): recipiente sujo
        # nao recebe comida nova; lava na pia com E mirando
        # a cuba, continua na mao limpo
        item["suja"] = false
        _atualizar_conteudo_recipiente(_carregando)
        _gesto(&"mexer_panela")  # K45: esfrega na pia (sem minigame)
        Audio.efeito("confirme", -5.0, true)
        aviso.emit("%s lavada — pode usar de novo"
            % String(item["rotulo"]).capitalize())
        atualizar_fantasma()
        return true
    return _colocar_no_fantasma()


func _colocar_no_fantasma() -> bool:
    var id := _carregando
    var item: Dictionary = _itens[id]
    var no: Node3D = item["no"]
    var local := _fantasma_local
    if local == "microondas":
        # Correcao C4: micro ocupado recusa segunda comida
        # (rede de seguranca alem do fantasma)
        var ocupante := _ocupante_micro()
        if ocupante != "" and ocupante != id:
            _ultimo_motivo = "Micro-ondas ocupado com %s — " \
                % _itens[ocupante]["rotulo"] \
                + "tire antes de pôr outra coisa"
            return false
    _overlay(no, null)
    if local == "lixeira":
        return _jogar_fora_passada()
    if local == "tigela_gato":
        # racao some na tigela; gato e chamado (C7)
        no.visible = false
        item["local"] = "tigela_gato"
        item["estado"] = "na_tigela"
        (item["forma"] as CollisionShape3D).disabled = true
        _carregando = ""
        _main._fase_a.definir_tigela_gato(true)
        var tigela: Node3D = _main._fase_a.item("tigela_gato")["no"]
        if _main._gato and _main._gato.has_method("ir_comer"):
            _main._gato.ir_comer(tigela.global_position,
                TEMPO_GATO_COMER)
        aviso.emit("Tigela do gato cheia — ele vem comer"
            if _main._gato.rota_livre_para_tigela() else
            "Tigela do gato cheia — porta fechada no caminho "
            + "dele; ele volta quando abrir")
        Audio.efeito("confirme", -5.0, true)
        Audio.gato_miado()  # tigela cheia chama (cooldown 45 s)
        item_colocado.emit(id, local)
        return true
    if local in ["geladeira", "freezer", "armario_baixo",
            "armario_alto"]:
        # devolve pro lugar de origem, dentro do movel
        var pai: Node = item["origem_pai"]
        if no.get_parent() != pai:
            remove_child(no)
            pai.add_child(no)
        no.transform = item["origem_transform"]
        item["local"] = local
    elif local == "mesa" and _main._pecas.has("mesa_jantar") \
            and _main._pecas["mesa_jantar"]["colocada"]:
        var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
        var global := no.global_transform
        remove_child(no)
        mesa.add_child(no)
        no.global_transform = global
        no.global_position = _fantasma_pos
        item["local"] = local
    else:
        no.global_position = _fantasma_pos
        no.rotation = Vector3(0.0, _yaw_item, 0.0)
        item["local"] = local
    (item["forma"] as CollisionShape3D).disabled = false
    _carregando = ""
    Audio.efeito("confirme", -5.0, true)
    item_colocado.emit(id, local)
    if local == "armario_alto" and _jogador \
            and _jogador.has_method("alcancar_alto"):
        _jogador.alcancar_alto()
    _ao_colocar(id, local)
    return true


func _segundos_restantes(comida: Dictionary,
        destino := "") -> int:
    # aviso honesto de tempo (Correcao C5): tirar e voltar
    # nao reseta, entao o aviso diz o que falta, nao o total.
    # Destino efetivo e o calor onde esta (C3: sobra na
    # panela do fogao cozinha no tempo do fogao).
    var efetivo := destino if destino in TEMPOS \
        else String(comida["destino"])
    if efetivo not in TEMPOS:
        efetivo = "fogao"
    var tempos: Array = TEMPOS[efetivo]
    return maxi(0, int(ceilf(float(tempos[0])
        - float(comida["tempo"]))))

func _ao_colocar(id: String, local: String) -> void:
    var item: Dictionary = _itens[id]
    if local == "fogao" and item["tipo"] == "panela" \
            and _primeira_comida_de(id) != "":
        var comida: Dictionary = _itens[
            _primeira_comida_de(id)]
        _gesto(&"mexer_panela")  # K45: mexe ao por no fogo
        aviso.emit("%s no fogo — pronta em ~%ds; monte a mesa enquanto espera" % [
            _nome_panela(),
            _segundos_restantes(comida, "fogao")])
    elif local == "forno" and _eh_recipiente(item) \
            and _primeira_comida_de(id) != "":
        aviso.emit("%s no forno — feche a porta pra cozinhar (~%ds)" % [
            _nome_recipiente_prato(id),
            _segundos_restantes(
                _itens[_primeira_comida_de(id)], "forno")])
    elif local == "microondas" and item["tipo"] == "comida":
        aviso.emit("No micro-ondas — feche a porta pra esquentar (~%ds)" \
            % _segundos_restantes(item))
    elif local == "microondas" \
            and item["tipo"] in ["xicara", "copo"]:
        aviso.emit("%s no micro-ondas — feche a porta " \
            % _nome_recipiente(item).capitalize()
            + "que o café fica pronto sozinho (~%ds)" \
            % maxi(0, int(ceilf(TEMPO_CAFE_MICRO
                - float(item.get("tempo_cafe", 0.0))))))
    elif local == "mesa" and item["tipo"] in \
            ["prato", "copo", "xicara", "talher"]:
        aviso.emit("%s no lugar d%s" % [item["rotulo"],
            "a mãe" if item["dono"] == "mae" else "o filho"])


## F com item na mao: volta pra origem (geladeira/armario/
## pote). Panela com comida volta com a comida dentro.
func devolver() -> bool:
    if _carregando == "":
        return false
    var id := _carregando
    var item: Dictionary = _itens[id]
    var no: Node3D = item["no"]
    _overlay(no, null)
    if id == "racao":
        no.visible = false
        item["local"] = "pote"
        item["estado"] = "no_pote"
        (item["forma"] as CollisionShape3D).disabled = true
        _carregando = ""
        Audio.efeito("selecionar_moveis", -3.0, true)
        return true
    var pai: Node = item["origem_pai"]
    if no.get_parent() != pai:
        remove_child(no)
        pai.add_child(no)
    no.transform = item["origem_transform"]
    no.visible = true
    (item["forma"] as CollisionShape3D).disabled = false
    item["local"] = _local_origem(id)
    _carregando = ""
    Audio.efeito("selecionar_moveis", -3.0, true)
    item_colocado.emit(id, item["local"])
    if item["local"] == "armario_alto" and _jogador \
            and _jogador.has_method("alcancar_alto"):
        _jogador.alcancar_alto()
    return true


func _local_origem(id: String) -> String:
    var item: Dictionary = _itens[id]
    match item["tipo"]:
        "comida":
            if not _main._fase_a.tem_item(id):
                return "bancada"  # despensa C3
            var origem: String = _main._fase_a.item(id)["origem"]
            return "freezer" if origem.begins_with("freezer") \
                else "geladeira"
        "panela", "forma":
            return "armario_baixo"
        "tigela":
            return "armario_alto"
        "racao":
            return "pote"
        "ingrediente_cafe":
            return "bancada"
        _:
            return "armario_alto"


## C3/K45/Lista 6: ingrediente no recipiente (panela,
## forma, tigela). Regras que ja existiam: recipiente
## sujo lava na pia antes (Correcao C4); ate 3 ingredientes
## distintos na panela/tigela e 5 na forma (bolo pede 4-5)
## ANTES de cozinhar; cozinhando/pronta nao entra mais
## nada; servir continua 2 porcoes -- ingrediente extra
## completa a refeicao, nao multiplica porcao. Mistura
## livre segue a regra antiga (mesmo destino); conjunto
## que cabe numa receita do utensilio entra mesmo cruzando
## destino (ovo do fogao + farinha do forno = bolo na
## forma; sobra do micro + ovo = mexido na panela).
## Destino microondas/nenhum fora de receita nao entra
## (micro vai no pote; sem-cozinhar nao cozinha). Acucar
## entra virtual: colher do pote, pote continua na mao.
## O motivo e o mesmo no prompt e na recusa (Correcao C5).
const MAX_INGREDIENTES_PANELA := 3

## Conjunto cabe em alguma receita (ingredientes+extras)
## do utensilio? E o que destrava cruzar destino.
func _cabe_em_receita(conjunto: Array,
        utensilio: String) -> bool:
    for receita in RECEITAS:
        if String(receita.get("utensilio", "")) \
                != utensilio:
            continue
        var cabe := true
        for id in conjunto:
            if id not in receita["ingredientes"] \
                    and id not in receita.get("extras", []):
                cabe = false
                break
        if cabe:
            return true
    return false


func _motivo_colocar_no_recipiente(comida_id: String,
        recipiente_id: String) -> String:
    var recipiente: Dictionary = _itens[recipiente_id]
    var utensilio: String = recipiente["tipo"]
    var nome_recipiente: String = recipiente["rotulo"]
    if recipiente["suja"]:
        return "%s suja — lave na pia primeiro " \
            % nome_recipiente.capitalize() \
            + "(pegue e E mirando a pia)"
    var lista := _conteudos_de(recipiente_id)
    var canonico := _canonico(comida_id)
    if canonico in _canonicos(lista):
        return "%s já está na %s" % [
            _rotulo_ingrediente(comida_id), nome_recipiente]
    if lista.size() >= int(MAX_INGREDIENTES[utensilio]):
        return "%s cheia (%s) — cozinha esses primeiro" % [
            nome_recipiente.capitalize(),
            _nomes_conteudos_de(recipiente_id)]
    var primeira_id := _primeira_comida_de(recipiente_id)
    if primeira_id != "" and utensilio != "tigela":
        var primeira: Dictionary = _itens[primeira_id]
        if primeira["estado"] != "crua" \
                or float(primeira["tempo"]) > 0.0:
            return "A %s já está cozinhando (%s) — " % [
                nome_recipiente,
                _nomes_conteudos_de(recipiente_id)] \
                + "não dá pra adicionar agora"
    if comida_id == "pote_acucar":
        # colher de acucar: so onde receita pede/aceita
        if _cabe_em_receita(
                _canonicos(lista) + ["acucar"], utensilio):
            return ""
        return "Açúcar aqui não entra — bolo/panqueca " \
            + "na forma/panela ou fruta na tigela"
    var comida: Dictionary = _itens[comida_id]
    if comida["estado"] in ["cozinhando", "pronta",
            "passada", "vazia"]:
        return "%s já está %s — sirva nos pratos" % [
            comida["rotulo"], _nome_estado_comida(comida)]
    var conjunto := _canonicos(lista) + [canonico]
    if _cabe_em_receita(conjunto, utensilio):
        return ""
    # mistura livre: regra antiga do mesmo destino
    var destino: String = comida["destino"]
    if utensilio == "tigela":
        return "%s não vai na tigela — tigela é fruta, " \
            % comida["rotulo"] \
            + "iogurte e sorvete, sem fogo"
    if destino == "microondas":
        return "%s é de micro-ondas: vai no pote, sem %s de metal" % [
            comida["rotulo"], nome_recipiente]
    if destino == "nenhum":
        return "%s não cozinha nesta rotina" \
            % comida["rotulo"]
    if utensilio == "forma" and destino != "forno":
        return "%s é do %s — forma é do forno (bolo, " % [
            comida["rotulo"], NOME_DESTINO[destino]] \
            + "arroz de forno, gratinado)"
    if primeira_id != "":
        var primeira2: Dictionary = _itens[primeira_id]
        if destino != primeira2["destino"]:
            return "%s é do %s e a %s já tem %s do %s — " % [
                comida["rotulo"], NOME_DESTINO[destino],
                nome_recipiente,
                _nomes_conteudos_de(recipiente_id),
                NOME_DESTINO[primeira2["destino"]]] \
                + "mistura só do mesmo destino ou de receita"
    return ""


func _motivo_colocar_na_panela(comida_id: String) -> String:
    return _motivo_colocar_no_recipiente(comida_id,
        "panela_guardada")


func _colocar_no_recipiente(comida_id: String,
        recipiente_id: String) -> bool:
    var recipiente: Dictionary = _itens[recipiente_id]
    var utensilio: String = recipiente["tipo"]
    _ultimo_motivo = _motivo_colocar_no_recipiente(
        comida_id, recipiente_id)
    if _ultimo_motivo != "":
        return false
    var lista := _conteudos_de(recipiente_id)
    if comida_id == "pote_acucar":
        # virtual: acucar entra, pote continua na mao
        lista.append("acucar")
        recipiente["conteudos"] = lista
        _atualizar_conteudo_recipiente(recipiente_id)
        _gesto(&"despejar_cozinha")
        Audio.efeito("confirme", -5.0, true)
        var dica_acucar := dica_receita(lista,
            {"utensilio": utensilio})
        aviso.emit("Açúcar na %s%s" % [
            recipiente["rotulo"],
            " · " + dica_acucar if dica_acucar != ""
            else ""])
        item_colocado.emit("acucar", utensilio)
        atualizar_fantasma()
        return true
    var comida: Dictionary = _itens[comida_id]
    var no: Node3D = comida["no"]
    var recipiente_no: Node3D = recipiente["no"]
    _overlay(no, null)
    if no.get_parent() != recipiente_no:
        no.get_parent().remove_child(no)
        recipiente_no.add_child(no)
    no.position = Vector3(0.0, 0.045, 0.0)
    no.rotation = Vector3.ZERO
    no.scale = Vector3.ONE * 0.55
    no.visible = false  # conteudo do recipiente representa
    (comida["forma"] as CollisionShape3D).disabled = true
    comida["local"] = utensilio  # "panela" como antes
    lista.append(comida_id)
    recipiente["conteudos"] = lista
    recipiente["comida_id"] = _primeira_comida_de(
        recipiente_id)
    _carregando = ""
    _atualizar_conteudo_recipiente(recipiente_id)
    _gesto(&"despejar_cozinha")  # K45: ingrediente vai c/ a mao
    Audio.efeito("confirme", -5.0, true)
    # aviso ensina o proximo passo da receita (ou diz que
    # ja virou prato nomeado); cozinhar livre continua
    var dica := dica_receita(lista, {"utensilio": utensilio})
    var sufixo_dica := " · %s" % dica if dica != "" else ""
    var destino_texto := "forno" if utensilio == "forma" \
        else "fogão" if utensilio == "panela" \
        else "mesa pra servir"
    if lista.size() == 1:
        aviso.emit("%s na %s — pode adicionar outro " % [
            comida["rotulo"], recipiente["rotulo"]]
            + "ingrediente ou leve pro %s%s" % [
                destino_texto, sufixo_dica])
    else:
        aviso.emit("%s entrou — %s com %s; leve pro %s " % [
            comida["rotulo"], recipiente["rotulo"],
            _nomes_conteudos_de(recipiente_id),
            destino_texto]
            + "ou adicione outro" + sufixo_dica)
    item_colocado.emit(comida_id, utensilio)
    return true


func _colocar_na_panela(comida_id: String) -> bool:
    return _colocar_no_recipiente(comida_id,
        "panela_guardada")


## F mirando o recipiente com comida crua: tira o ULTIMO
## ingrediente de volta pra mao (regra do C3; com 1 so,
## igual a antes). Depois que comecou a cozinhar, nao
## tira: serve ou espera passar do ponto. Acucar virtual
## nao volta (colher ja foi). Panela ja ligada no main;
## forma/tigela esperam o gancho do relatorio Lista 6.
func tirar_do_recipiente(recipiente_id: String) -> bool:
    _ultimo_motivo = ""
    var recipiente: Dictionary = _itens.get(
        recipiente_id, {})
    var lista := _conteudos_de(recipiente_id)
    if recipiente.is_empty() or lista.is_empty() \
            or _carregando != "":
        return false
    if _main.has_method("_item_na_mao") \
            and _main._item_na_mao() != "":
        _ultimo_motivo = "Mãos ocupadas com %s — pouse ou " \
            % _main._item_na_mao() + "devolva (F) primeiro"
        return false
    var comida_id: String = lista[lista.size() - 1]
    if not _itens.has(comida_id):
        _ultimo_motivo = "O açúcar já foi — não dá pra tirar"
        return false
    var comida: Dictionary = _itens[comida_id]
    if recipiente["tipo"] != "tigela" \
            and (comida["estado"] != "crua" \
            or float(comida["tempo"]) > 0.0):
        _ultimo_motivo = "Já começou a cozinhar — não dá pra tirar de volta"
        return false
    var no: Node3D = comida["no"]
    lista.pop_back()
    recipiente["conteudos"] = lista
    # Limpar antes de recalcular: com a lista vazia, o
    # comida_id antigo seria lido como save antigo por
    # _conteudos_de e o ingrediente tirado ressuscitaria
    # dentro do recipiente (bug Lista 6, Fase C).
    recipiente["comida_id"] = ""
    recipiente["comida_id"] = _primeira_comida_de(
        recipiente_id)
    if no.get_parent() != self:
        no.get_parent().remove_child(no)
        add_child(no)
    no.scale = Vector3.ONE
    no.visible = true
    no.global_position = (recipiente["no"] as Node3D) \
        .global_position + Vector3(0.0, 0.12, 0.0)
    comida["local"] = "mao"
    _carregando = comida_id
    _yaw_item = 0.0
    (comida["forma"] as CollisionShape3D).disabled = true
    _atualizar_conteudo_recipiente(recipiente_id)
    Audio.efeito("selecionar_moveis", -3.0, true)
    aviso.emit("%s fora da %s, de volta na mão%s" % [
        comida["rotulo"], recipiente["rotulo"],
        " (ficou %s)" % _nomes_conteudos_de(recipiente_id)
        if not lista.is_empty() else ""])
    atualizar_fantasma()
    return true


func tirar_da_panela() -> bool:
    return tirar_do_recipiente("panela_guardada")


# ---------- fantasma (superficies + regras de destino) ----------

func atualizar_fantasma() -> void:
    if _carregando == "":
        return
    var item: Dictionary = _itens[_carregando]
    var no: Node3D = item["no"]
    if copo_pronto_na_mao() or suco_na_mao():
        # Ajuste 4: E/T bebe, nao pousa -- sem fantasma
        # verde; recipiente segurado na frente da camera
        # (suco idem: E bebe, F guarda o copo)
        _fantasma_valido = false
        _fantasma_local = ""
        _fantasma_motivo = "E/T — beber o café pronto" \
            if copo_pronto_na_mao() else "E — beber o suco"
        var dir_cam := -_camera.global_transform.basis.z
        no.global_position = _camera.global_position \
            + dir_cam * 0.62 + Vector3(0.0, -0.38, 0.0)
        no.rotation = Vector3(0.0, _yaw_item, 0.0)
        _overlay(no, null)
        return
    var origem := _camera.global_position
    var direcao := -_camera.global_transform.basis.z
    var candidato := _candidato_fantasma(item, origem, direcao)
    if candidato.is_empty():
        no.global_position = origem + direcao * 1.5 \
            + Vector3(0.0, -0.25, 0.0)
        no.rotation = Vector3(0.0, _yaw_item, 0.0)
        _fantasma_valido = false
        _fantasma_local = ""
        _fantasma_motivo = "vermelho = não cabe"
        _overlay(no, _mat_ruim)
        return
    _fantasma_local = candidato["local"]
    _fantasma_pos = candidato["pos"]
    _fantasma_motivo = candidato["motivo"]
    _fantasma_valido = bool(candidato["valido"])
    no.global_position = _fantasma_pos
    no.rotation = Vector3(0.0, _yaw_item, 0.0)
    _overlay(no, _mat_ok if _fantasma_valido else _mat_ruim)


## Candidatos em ordem de prioridade: origem/tigela (mira
## perto), micro/forno (interior), pia, fogao, mesa, bancada.
## Recusa de destino vira motivo legivel no prompt (C4).
func _candidato_fantasma(item: Dictionary, origem: Vector3,
        direcao: Vector3) -> Dictionary:
    # origem (devolver) e tigela: raio passando perto do ponto
    var especial := _candidato_especial(item, origem, direcao)
    if not especial.is_empty():
        return especial
    var candidatos: Array = []
    var micro := _candidato_micro(item, origem, direcao)
    if not micro.is_empty():
        candidatos.append(micro)
    var forno := _candidato_plano(item, origem, direcao, "forno",
        GRADE_FORNO, Vector2(0.27, 0.24), GRADE_FORNO)
    if not forno.is_empty():
        candidatos.append(forno)
    var pia := _candidato_plano(item, origem, direcao, "pia",
        Vector3(1.75, 0.80, -5.55), Vector2(0.28, 0.20),
        Vector3.ZERO)
    if not pia.is_empty():
        candidatos.append(pia)
    var fogao := _candidato_plano(item, origem, direcao, "fogao",
        Vector3(1.05, 0.90, -5.55), Vector2(0.30, 0.31),
        Vector3.ZERO)
    if not fogao.is_empty():
        candidatos.append(fogao)
    var mesa := _candidato_mesa(item, origem, direcao)
    if not mesa.is_empty():
        candidatos.append(mesa)
    for dados in [[Vector3(2.25, 0.97, -5.60), Vector2(2.05, 0.27)],
            [Vector3(4.10, 0.97, -4.90), Vector2(0.27, 0.31)]]:
        var bancada := _candidato_plano(item, origem, direcao,
            "bancada", dados[0], dados[1], Vector3.ZERO)
        if not bancada.is_empty():
            candidatos.append(bancada)
    if candidatos.is_empty():
        return {}
    # primeiro candidato na ordem de prioridade acima; bancada
    # norte/leste desempata pela distancia do raio
    var escolhido: Dictionary = candidatos[0]
    for c in candidatos:
        if c["local"] == "bancada" \
                and escolhido["local"] == "bancada" \
                and float(c["t"]) < float(escolhido["t"]):
            escolhido = c
    _validar_candidato(item, escolhido)
    return escolhido


## Comida passada do ponto descartavel na mao: comida solta,
## recipiente com passada ou prato servido passado.
func _descartavel_passada(item: Dictionary) -> bool:
    match String(item["tipo"]):
        "comida", "prato":
            return item["estado"] == "passada"
        "panela", "forma":
            var comida_id := _primeira_comida_de(
                _carregando)
            return comida_id != "" \
                and _itens[comida_id]["estado"] == "passada"
    return false


## Joga a comida passada fora na lixeira: panela/prato ficam
## na mao sujos (lavar na pia continua); comida solta some
## como consumida (save antigo restaura igual ao servir).
## Sem punicao nova e sem encher o lixo (K34 segue dono).
func _jogar_fora_passada() -> bool:
    var id := _carregando
    var item: Dictionary = _itens[id]
    if not _descartavel_passada(item):
        return false
    _gesto(&"despejar_cozinha")
    Audio.efeito("confirme", -5.0, true)
    if item["tipo"] == "prato":
        item["estado"] = "sujo"
        item["progresso"] = 0.0
        item["receita"] = ""
        item["prato_nome"] = ""
        _atualizar_conteudo_prato(id)
        aviso.emit("Jogou a comida passada fora — " \
            + "prato sujo vai pra pia")
    elif _eh_recipiente(item):
        var consumidas := _conteudos_de(id)
        item["comida_id"] = ""
        item["conteudos"] = []
        item["suja"] = true
        for comida_id in consumidas:
            _consumir_comida(comida_id)
        _atualizar_conteudo_recipiente(id)
        aviso.emit("Jogou a comida passada fora — " \
            + "%s suja vai pra pia" % item["rotulo"])
    else:
        _consumir_comida(id)
        _carregando = ""
        aviso.emit("Jogou %s passada fora na lixeira" \
            % item["rotulo"])
    atualizar_fantasma()
    return true


## Comida consumida/descartada: some da vista, fica
## "consumida" p/ save anterior poder restaurar (mesmo
## caminho do _servir ao acabar as porcoes).
func _consumir_comida(comida_id: String) -> void:
    if not _itens.has(comida_id):
        return
    var consumida: Dictionary = _itens[comida_id]
    consumida["estado"] = "vazia"
    var no_comida: Node3D = consumida["no"]
    if no_comida.get_parent() != self:
        no_comida.get_parent().remove_child(no_comida)
        add_child(no_comida)
    no_comida.visible = false
    no_comida.scale = Vector3.ONE
    (consumida["forma"] as CollisionShape3D).disabled = true
    consumida["local"] = "consumida"


func _candidato_especial(item: Dictionary, origem: Vector3,
        direcao: Vector3) -> Dictionary:
    if item["tipo"] == "racao":
        var tigela: Node3D = _main._fase_a.item("tigela_gato")["no"]
        var centro := tigela.global_position \
            + Vector3(0.0, 0.06, 0.0)
        if _raio_perto(origem, direcao, centro, 0.32):
            var cheia := tigela_gato_cheia()
            return {"local": "tigela_gato", "pos": centro,
                "t": origem.distance_to(centro),
                "valido": not cheia,
                "motivo": "a tigela do gato já está cheia"
                if cheia else ""}
        return {}
    # Ajuste pre-Lista4: passada do ponto na mao mirando a
    # lixeira da cozinha = jogar fora (E). So passada:
    # pronta/crua nao descartam sem querer, sem punicao nova.
    if _descartavel_passada(item) and _raio_perto(origem,
            direcao, POS_LIXEIRA_COZINHA, 0.45):
        return {"local": "lixeira",
            "pos": POS_LIXEIRA_COZINHA,
            "t": origem.distance_to(POS_LIXEIRA_COZINHA),
            "valido": true, "motivo": ""}
    # devolver pra origem: comida->geladeira/freezer,
    # panela->armario baixo, louca->armario alto
    var local_origem := _local_origem(_carregando)
    var pai: Node = item["origem_pai"]
    if pai == null or not (pai is Node3D):
        return {}
    var centro_origem: Vector3 = (pai as Node3D).global_transform \
        * (item["origem_transform"] as Transform3D).origin
    if not _raio_perto(origem, direcao, centro_origem, 0.30):
        return {}
    var aberto := true
    var nome_porta := ""
    match local_origem:
        "geladeira":
            aberto = _main._cozinha.esta_aberto(PORTA_GELADEIRA)
            nome_porta = "a geladeira"
        "freezer":
            aberto = _main._cozinha.esta_aberto(PORTA_FREEZER)
            nome_porta = "o freezer"
        "armario_baixo":
            # Ajuste 2: devolver tambem e por lado -- a
            # folha do lado da origem tem que estar aberta
            aberto = _folha_do_lado_aberta(PORTAS_BAIXO,
                CENTRO_X_BAIXO, centro_origem.x)
            nome_porta = "o armário baixo"
        "armario_alto":
            aberto = _folha_do_lado_aberta(PORTAS_ALTO,
                CENTRO_X_ALTO, centro_origem.x)
            nome_porta = "o armário alto"
    return {"local": local_origem, "pos": centro_origem,
        "t": origem.distance_to(centro_origem),
        "valido": aberto,
        "motivo": "" if aberto else
        "abra %s pra devolver" % nome_porta}


func _raio_perto(origem: Vector3, direcao: Vector3,
        ponto: Vector3, raio: float) -> bool:
    var para := ponto - origem
    var t := para.dot(direcao)
    if t < 0.3 or t > 4.2:
        return false
    return (origem + direcao * t).distance_to(ponto) <= raio


func _ponto_no_plano(origem: Vector3, direcao: Vector3,
        altura: float) -> Dictionary:
    if absf(direcao.y) < 0.02:
        return {}
    var t := (altura - origem.y) / direcao.y
    if t < 0.3 or t > 4.2:
        return {}
    return {"ponto": origem + direcao * t, "t": t}


func _candidato_plano(item: Dictionary, origem: Vector3,
        direcao: Vector3, local: String, centro: Vector3,
        meia: Vector2, snap: Vector3) -> Dictionary:
    var plano := _ponto_no_plano(origem, direcao, centro.y)
    if plano.is_empty():
        return {}
    var ponto: Vector3 = plano["ponto"]
    var raio := float(item["raio"])
    if absf(ponto.x - centro.x) > meia.x + raio \
            or absf(ponto.z - centro.z) > meia.y + raio:
        return {}
    var pos := snap
    if snap == Vector3.ZERO:
        pos = Vector3(
            clampf(ponto.x, centro.x - meia.x + raio,
                centro.x + meia.x - raio),
            centro.y,
            clampf(ponto.z, centro.z - meia.y + raio,
                centro.z + meia.y - raio))
        if local == "fogao":
            var melhor := BOCAS[0]
            var menor := 1e9
            for boca in BOCAS:
                var d := Vector2(pos.x - boca.x,
                    pos.z - boca.z).length()
                if d < menor:
                    menor = d
                    melhor = boca
            pos = melhor
        if local == "pia" and item["tipo"] == "prato":
            pos.y += _altura_pilha_pia()
        # K46: ima suave pros pontos naturais -- centro da
        # cuba e escorredor da bancada (onde a louca lavada
        # ja nasce); longe deles, pousa onde mirar.
        if local == "pia" and Vector2(pos.x - centro.x,
                pos.z - centro.z).length() < 0.14:
            pos.x = centro.x
            pos.z = centro.z
        if local == "bancada" and Vector2(pos.x - 2.18,
                pos.z + 5.62).length() < 0.18:
            pos.x = 2.18
            pos.z = -5.62 
    return {"local": local, "pos": pos, "t": plano["t"],
        "valido": true, "motivo": ""}


func _altura_pilha_pia() -> float:
    var n := 0
    for id in _itens:
        if id != _carregando and _itens[id]["tipo"] == "prato" \
                and _itens[id]["local"] == "pia":
            n += 1
    # pratos do conjunto em uso tambem empilham na cuba
    for id in _main._cozinha.ids_utensilios():
        if id.begins_with("prato") \
                and _main._cozinha.superficie_utensilio(id) == "pia":
            n += 1
    return n * 0.024


func _candidato_micro(item: Dictionary, origem: Vector3,
        direcao: Vector3) -> Dictionary:
    if not _main._pecas.has("microondas") \
            or not _main._pecas["microondas"]["colocada"]:
        return {}
    var micro: Node3D = _main._pecas["microondas"]["no"]
    var prato_local := Vector3(-0.075, 0.045, -0.01)
    var centro: Vector3 = micro.global_transform * prato_local
    var plano := _ponto_no_plano(origem, direcao, centro.y)
    if plano.is_empty():
        return {}
    var ponto: Vector3 = plano["ponto"]
    var local_ponto: Vector3 = micro.global_transform \
        .affine_inverse() * ponto
    if local_ponto.x < -0.30 or local_ponto.x > 0.16 \
            or local_ponto.z < -0.22 or local_ponto.z > 0.24:
        return {}
    return {"local": "microondas", "pos": centro,
        "t": plano["t"], "valido": true, "motivo": ""}


func _candidato_mesa(item: Dictionary, origem: Vector3,
        direcao: Vector3) -> Dictionary:
    if not _main._pecas.has("mesa_jantar") \
            or not _main._pecas["mesa_jantar"]["colocada"]:
        return {}
    var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
    var centro := mesa.global_position + Vector3(0.0, 0.79, 0.0)
    var plano := _ponto_no_plano(origem, direcao, centro.y)
    if plano.is_empty():
        return {}
    var ponto: Vector3 = plano["ponto"]
    var local_ponto: Vector3 = mesa.global_transform \
        .affine_inverse() * ponto
    var raio := float(item["raio"])
    if absf(local_ponto.x) > 0.68 + raio \
            or absf(local_ponto.z) > 0.39 + raio:
        return {}
    var local_pos := Vector3(
        clampf(local_ponto.x, -0.68 + raio, 0.68 - raio), 0.79,
        clampf(local_ponto.z, -0.39 + raio, 0.39 - raio))
    # encaixe suave no lugar da mae/filho (C6)
    if LUGARES.has(_carregando):
        var lugar: Vector3 = LUGARES[_carregando]
        if Vector2(local_pos.x - lugar.x,
                local_pos.z - lugar.z).length() < 0.30:
            local_pos = lugar
    return {"local": "mesa",
        "pos": mesa.global_transform * local_pos,
        "t": plano["t"], "valido": true, "motivo": ""}


## Quem ocupa o micro-ondas agora (comida ou xicara de
## cafe; copo so legado), ou "": um por vez, nos dois
## sentidos.
func _ocupante_micro() -> String:
    for id in _itens:
        if _itens[id]["tipo"] in ["comida", "copo",
                "xicara"] \
                and _itens[id]["local"] == "microondas":
            return id
    return ""

## Regras de destino/recusa por superficie (C4) + sobreposicao.
func _validar_candidato(item: Dictionary,
        candidato: Dictionary) -> void:
    var local: String = candidato["local"]
    var tipo: String = item["tipo"]
    var motivo := ""
    match local:
        "microondas":
            if tipo in ["panela", "forma"]:
                motivo = "micro-ondas não aceita %s de metal" \
                    % item["rotulo"]
            elif tipo == "tigela":
                motivo = "tigela é sem fogo — sirva nos pratos"
            elif tipo == "comida" \
                    and item["destino"] != "microondas":
                motivo = "%s é do %s, não do micro-ondas" % [
                    item["rotulo"],
                    NOME_DESTINO[item["destino"]]] \
                    if item["destino"] != "nenhum" else \
                    "%s não cozinha nesta rotina" % item["rotulo"]
            elif tipo in ["xicara", "copo"]:
                # Ajuste 4: so xicara com cafe+acucar entra
                # (copo so legado de save antigo, ja com
                # cafe); sujo/vazio/sem acucar/pronto e
                # copo com suco recusam ensinando
                var cafe_copo := cafe_do_copo(_carregando)
                var nome_rec := _nome_recipiente(item)
                if bool(item.get("suco", false)):
                    motivo = "copo com suco não vai no " \
                        + "micro-ondas — E bebe"
                elif item["estado"] == "sujo":
                    motivo = "%s %s não entra — lave " % [
                        nome_rec,
                        "suja" if tipo == "xicara"
                        else "sujo"] + "na pia primeiro"
                elif cafe_copo == "":
                    motivo = "%s vazia — pouse na bancada, " \
                        % nome_rec.capitalize() \
                        + "pegue a caixa de café e o açúcar " \
                        + "primeiro" \
                        if tipo == "xicara" else \
                        "copo vazio — café vai na xícara " \
                        + "(armário alto); copo é água/suco"
                elif cafe_copo == "po":
                    motivo = "falta o açúcar — pouse a " \
                        + "xícara e pegue o pote antes do " \
                        + "micro-ondas"
                elif cafe_copo == "pronto":
                    motivo = "café já pronto — E/T bebe"
                elif _ocupante_micro() != "" \
                        and _ocupante_micro() != _carregando:
                    motivo = "micro-ondas ocupado com %s — tire antes" \
                        % _itens[_ocupante_micro()]["rotulo"]
                elif not _main._cozinha.esta_aberto(PORTA_MICRO):
                    motivo = "abra o micro-ondas primeiro"
            elif tipo != "comida":
                motivo = "micro-ondas é pra comida, não pra louça"
            elif _ocupante_micro() != "" \
                    and _ocupante_micro() != _carregando:
                # Correcao C4: micro ocupado recusa a segunda
                # (comida ou xicara de cafe, nos dois sentidos)
                motivo = "micro-ondas ocupado com %s — tire antes" \
                    % _itens[_ocupante_micro()]["rotulo"]
            elif not _main._cozinha.esta_aberto(PORTA_MICRO):
                motivo = "abra o micro-ondas primeiro"
        "forno":
            if tipo in ["panela", "forma"]:
                var comida_id := _primeira_comida_de(
                    _carregando)
                var receita_forno := receita_de(
                    _conteudos_de(_carregando),
                    {"utensilio": tipo, "destino": "forno"})
                if tipo == "panela" and comida_id != "" \
                        and _itens[comida_id]["destino"] \
                        != "forno" \
                        and receita_forno.is_empty():
                    motivo = "%s é do %s, não do forno" % [
                        _itens[comida_id]["rotulo"],
                        NOME_DESTINO[
                            _itens[comida_id]["destino"]]] \
                        if _itens[comida_id]["destino"] \
                        != "nenhum" else \
                        "%s não cozinha no forno" \
                        % _itens[comida_id]["rotulo"]
                elif not _main._cozinha.esta_aberto(PORTA_FORNO):
                    motivo = "abra o forno primeiro"
            elif tipo == "tigela":
                motivo = "tigela é sem fogo — sirva nos pratos"
            elif tipo == "comida":
                motivo = "%s vai na forma primeiro" \
                    % item["rotulo"] \
                    if item["destino"] == "forno" else \
                    "%s é do %s, não do forno" % [item["rotulo"],
                        NOME_DESTINO[item["destino"]]] \
                    if item["destino"] != "nenhum" else \
                    "%s não cozinha nesta rotina" % item["rotulo"]
            else:
                motivo = "forno é pra forma/panela com comida"
        "fogao":
            if tipo == "panela":
                var comida_id2 := _primeira_comida_de(
                    _carregando)
                var receita_fogao := receita_de(
                    _conteudos_de(_carregando),
                    {"utensilio": "panela",
                    "destino": "fogao"})
                if comida_id2 != "" \
                        and _itens[comida_id2]["destino"] \
                        != "fogao" \
                        and receita_fogao.is_empty() \
                        and not _cabe_em_receita(
                            _canonicos(_conteudos_de(
                                _carregando)), "panela"):
                    motivo = "%s é do %s, não do fogão" % [
                        _itens[comida_id2]["rotulo"],
                        NOME_DESTINO[
                            _itens[comida_id2]["destino"]]] \
                        if _itens[comida_id2]["destino"] \
                        != "nenhum" else \
                        "%s não cozinha no fogão" \
                        % _itens[comida_id2]["rotulo"]
            elif tipo == "forma":
                motivo = "forma é do forno, não da boca do fogão"
            elif tipo == "tigela":
                motivo = "tigela é sem fogo — sirva nos pratos"
            elif tipo == "comida":
                motivo = "%s vai na panela primeiro" \
                    % item["rotulo"] \
                    if item["destino"] == "fogao" else \
                    "%s é do %s, não do fogão" % [item["rotulo"],
                        NOME_DESTINO[item["destino"]]] \
                    if item["destino"] != "nenhum" else \
                    "%s não cozinha nesta rotina" % item["rotulo"]
            else:
                motivo = "boca do fogão é pra panela"
        "pia":
            if tipo == "racao":
                motivo = "ração vai na tigela do gato"
        "mesa", "bancada":
            if tipo == "racao":
                motivo = "ração vai na tigela do gato"
    if tipo == "ingrediente_cafe" and local in [
            "microondas", "forno", "fogao", "pia"]:
        # K44: caixa/pote pousam na bancada/mesa ou voltam
        # com F; nao entram em aparelho nem na pia
        motivo = "%s não vai aí — pouse na bancada ou " \
            % item["rotulo"].capitalize() \
            + "devolva com F"
    if motivo == "" and local in ["bancada", "mesa", "fogao",
            "pia"]:
        # lavar a panela suja enxagua por cima da cuba: prato
        # empilhado na pia nao bloqueia (Correcao C4)
        var lavando: bool = local == "pia" \
            and _eh_recipiente(item) and item["suja"]
        if not lavando and _sobrepoe(item, candidato["pos"],
                local):
            motivo = "sem espaço aqui — outro item no caminho"
    candidato["valido"] = motivo == ""
    candidato["motivo"] = motivo


func _sobrepoe(item: Dictionary, alvo: Vector3,
        local: String) -> bool:
    for id in _itens:
        if id == _carregando:
            continue
        var outro: Dictionary = _itens[id]
        if outro["local"] not in ["bancada", "mesa", "fogao",
                "pia"]:
            continue
        if local == "pia" and item["tipo"] == "prato" \
                and outro["tipo"] == "prato" \
                and outro["local"] == "pia":
            continue  # pilha de pratos na cuba
        var pos: Vector3 = (outro["no"] as Node3D).global_position
        if absf(pos.y - alvo.y) > 0.16:
            continue
        var d := Vector2(pos.x - alvo.x, pos.z - alvo.z).length()
        if d < (float(item["raio"]) + float(outro["raio"])) \
                * 0.72:
            return true
    return false


# ---------- cozimento (C5) ----------

## Recipientes no calor agora (Correcao C4: cozimento
## paralelo -- panela no fogao/forno E comida no micro
## cozinham independentes; porta aberta pausa forno/micro).
func _recipientes_no_calor() -> Array:
    var lista: Array = []
    for recipiente_id in ["panela_guardada",
            "forma_guardada"]:
        var recipiente: Dictionary = _itens.get(
            recipiente_id, {})
        if recipiente.is_empty() \
                or _primeira_comida_de(recipiente_id) == "":
            continue
        if recipiente["local"] == "fogao" \
                and recipiente_id == "panela_guardada":
            lista.append(recipiente_id)
        elif recipiente["local"] == "forno" \
                and not _main._cozinha.esta_aberto(
                    PORTA_FORNO):
            lista.append(recipiente_id)
    for id in _itens:
        var item: Dictionary = _itens[id]
        if item["tipo"] == "comida" \
                and item["local"] == "microondas" \
                and not _main._cozinha.esta_aberto(PORTA_MICRO):
            lista.append(id)
        # Ajuste 4: xicara com cafe+acucar esquenta igual
        # (copo so legado; porta aberta pausa, pronto sai)
        if item["tipo"] in ["xicara", "copo"] \
                and item["local"] == "microondas" \
                and cafe_do_copo(id) == "po_acucar" \
                and not _main._cozinha.esta_aberto(PORTA_MICRO):
            lista.append(id)
    return lista


func _comida_do_recipiente(recipiente_id: String) -> Dictionary:
    if recipiente_id in RECIPIENTES_C3:
        return _itens.get(
            _primeira_comida_de(recipiente_id), {})
    return _itens.get(recipiente_id, {})


var _tempo_timers := 0.0  # G2: cozimento/comer 10x/s


func _process(delta: float) -> void:
    _tempo += delta
    _tempo_timers += delta
    if _tempo_timers >= 0.1:
        _processar_cozimento(_tempo_timers)
        _processar_comer(_tempo_timers)
        _tempo_timers = 0.0
    # vapor sobe e desce devagar (panela e pratos servidos)
    for id in ["panela_guardada", "forma_guardada",
            "tigela_guardada", "prato_mae", "prato_filho",
            "copo_mae", "copo_filho", "xicara_mae",
            "xicara_filho"]:
        if not _itens.has(id):
            continue
        var conteudo: Dictionary = _itens[id]["conteudo"]
        if conteudo.is_empty():
            continue
        var vapor: Node3D = conteudo["vapor"]
        if vapor.visible:
            vapor.position.y = float(conteudo["altura_vapor"]) \
                + sin(_tempo * 2.2) * 0.012


## Avanca o cozimento (tempo real no jogo; testes chamam com
## segundos simulados, sem esperar o relogio de verdade).
func avancar_tempo(segundos: float) -> void:
    _processar_cozimento(segundos)


func _processar_cozimento(delta: float) -> void:
    var recipientes := _recipientes_no_calor()
    var cozinhando_agora := false
    var micro_cozinhando := false
    for recipiente in recipientes:
        var comida := _comida_do_recipiente(recipiente)
        if comida.is_empty() or comida["estado"] == "vazia":
            continue
        if comida["tipo"] in ["xicara", "copo"]:
            # Ajuste 4: pronto automatico em tempo curto,
            # com aviso e vapor; nao passa do ponto depois
            cozinhando_agora = true
            micro_cozinhando = true
            comida["tempo_cafe"] = float(
                comida.get("tempo_cafe", 0.0)) + delta
            (comida["no"] as Node3D).rotation.y += delta * 1.4
            if float(comida["tempo_cafe"]) \
                    >= TEMPO_CAFE_MICRO:
                comida["cafe"] = "pronto"
                _atualizar_conteudo_copo(recipiente)
                cozimento_mudou.emit(recipiente, "cafe_pronto")
                Audio.efeito("microondas_bip")  # apitou: cafe pronto
                aviso.emit("Café pronto! Abra o micro-ondas, " \
                    + "pegue a %s e beba (E/T)"
                    % _nome_recipiente(comida))
            continue
        cozinhando_agora = true
        if recipiente not in RECIPIENTES_C3:
            micro_cozinhando = true
        # destino efetivo: o calor onde o recipiente esta
        # (C3 cruza destino de ingrediente; micro solto idem)
        var destino: String = comida["destino"]
        if recipiente in RECIPIENTES_C3:
            destino = String(
                _itens[recipiente]["local"])
        if destino not in TEMPOS:
            destino = "fogao"
        var tempos: Array = TEMPOS[destino]
        var antes: String = comida["estado"]
        comida["tempo"] = float(comida["tempo"]) + delta
        var tempo := float(comida["tempo"])
        var novo := "cozinhando"
        if tempo >= float(tempos[0]) + float(tempos[1]):
            novo = "passada"
        elif tempo >= float(tempos[0]):
            novo = "pronta"
        if novo != antes:
            comida["estado"] = novo
            cozimento_mudou.emit(_id_da_comida(comida), novo)
            if novo == "pronta":
                if destino == "microondas":
                    Audio.efeito("microondas_bip")  # apitou: pronta
                else:
                    Audio.efeito("confirme", 0.0, true)
                aviso.emit("%s pronta! Tire do %s e sirva — esquecer passa do ponto" % [
                    _nome_recipiente_prato(recipiente)
                    if recipiente in RECIPIENTES_C3
                    else comida["rotulo"],
                    NOME_DESTINO[destino]])
            elif novo == "passada":
                if destino == "microondas":
                    Audio.efeito("microondas_bip")  # apitou e passou
                Audio.efeito("select", 2.0, true)
                aviso.emit("%s passou do ponto… ainda dá pra servir" \
                    % (_nome_recipiente_prato(recipiente)
                    if recipiente in RECIPIENTES_C3
                    else comida["rotulo"]))
        if recipiente in RECIPIENTES_C3:
            _sincronizar_conteudos_de(recipiente)
        else:
            # prato giratorio do micro-ondas
            var no: Node3D = comida["no"]
            no.rotation.y += delta * 1.4
    if not recipientes.is_empty():
        _atualizar_conteudo_panela()
        _atualizar_conteudo_recipiente("forma_guardada")
    # brilhos e som acompanham o calor
    var panela: Dictionary = _itens.get("panela_guardada", {})
    var forma_item: Dictionary = _itens.get(
        "forma_guardada", {})
    _boca_glow.visible = not panela.is_empty() \
        and panela["local"] == "fogao" \
        and _primeira_comida_de("panela_guardada") != ""
    if _boca_glow.visible:
        _boca_glow.position = (panela["no"] as Node3D) \
            .global_position + Vector3(0.0, 0.006, 0.0)
    _forno_glow.visible = (
        (not panela.is_empty()
            and panela["local"] == "forno"
            and _primeira_comida_de("panela_guardada")
                != "")
        or (not forma_item.is_empty()
            and forma_item["local"] == "forno"
            and _primeira_comida_de("forma_guardada")
                != "")) \
        and not _main._cozinha.esta_aberto(PORTA_FORNO)
    _micro_glow.visible = micro_cozinhando
    # micro tem loop proprio (microondas_funcionando do Lukas);
    # o loop "cozinhando" fica p/ panela no fogao/forno
    if micro_cozinhando and not _som_micro:
        _som_micro = true
        Audio.microondas_funcionando(true)
    elif not micro_cozinhando and _som_micro:
        _som_micro = false
        Audio.microondas_funcionando(false)
    var panela_cozinhando := cozinhando_agora \
        and not micro_cozinhando
    if panela_cozinhando and not _som_cozinhando:
        _som_cozinhando = true
        Audio.cozinhando(true)
    elif not panela_cozinhando and _som_cozinhando:
        _som_cozinhando = false
        if not _main._preparando:
            Audio.cozinhando(false)


func _id_da_comida(comida: Dictionary) -> String:
    for id in _itens:
        if _itens[id] == comida:
            return id
    return ""


# ---------- servir (C8) e comer (C9) ----------

## Por que nao da pra servir neste prato agora, ou "".
## Mesmo motivo no prompt e na recusa (Correcao C5).
func _motivo_servir(prato_id: String) -> String:
    if _carregando == "" or not _itens.has(prato_id):
        return "Isso não serve comida"
    var prato: Dictionary = _itens[prato_id]
    var item: Dictionary = _itens[_carregando]
    var comida := {}
    if _eh_recipiente(item):
        var comida_id := _primeira_comida_de(_carregando)
        if comida_id == "":
            return "A %s está vazia" % item["rotulo"]
        comida = _itens[comida_id]
    elif item["tipo"] == "comida":
        comida = item
    else:
        return "Isso não serve comida"
    if item["tipo"] != "tigela" \
            and comida["estado"] in ["crua", "cozinhando"]:
        return "%s ainda está %s — espera ficar pronta" % [
            _nomes_conteudos_de(_carregando)
            if _eh_recipiente(item)
            else comida["rotulo"],
            _nome_estado_comida(comida)]
    if comida["estado"] == "vazia" \
            or int(comida["porcoes"]) <= 0:
        return "Acabou — não tem mais porção"
    if prato["local"] != "mesa" \
            or not _main._pecas["mesa_jantar"]["colocada"]:
        return "Ponha o prato na mesa primeiro"
    if prato["estado"] == "sujo":
        return "Esse prato está sujo — vai pra pia"
    if prato["estado"] in ["pronta", "passada"]:
        return "Esse prato já está servido"
    return ""

func _servir(prato_id: String) -> bool:
    _ultimo_motivo = _motivo_servir(prato_id)
    if _ultimo_motivo != "":
        return false
    var prato: Dictionary = _itens[prato_id]
    var item: Dictionary = _itens[_carregando]
    var comida: Dictionary = _itens[
        _primeira_comida_de(_carregando)] \
        if _eh_recipiente(item) else item
    prato["estado"] = "pronta" \
        if item["tipo"] == "tigela" else comida["estado"]
    prato["progresso"] = 0.0
    # K45/C3: prato guarda receita+nome (antes da 2a porcao
    # consumir os ingredientes); comida solta do micro
    # sem recipiente = sem receita, nome e o rotulo dela
    if _eh_recipiente(item):
        var ctx := {"utensilio": item["tipo"]}
        var receita := receita_de(
            _conteudos_de(_carregando), ctx)
        prato["receita"] = String(receita.get("id", ""))
        prato["prato_nome"] = nome_prato_de(
            _conteudos_de(_carregando), ctx)
    else:
        prato["receita"] = ""
        prato["prato_nome"] = String(comida["rotulo"])
    comida["porcoes"] = int(comida["porcoes"]) - 1
    _atualizar_conteudo_prato(prato_id)
    _gesto(&"servir_cozinha")  # K45: duas maos inclinam a panela
    Audio.efeito("confirme", -4.0, true)
    var depois := ""
    if prato["dono"] == "mae":
        depois = " — sente na cadeira dela pra comer" \
            if _prato_perto_da_cadeira(prato_id) else \
            " — prato longe da cadeira dela, aproxima"
    elif _main._filho.esta_dormindo() \
            or _main._filho.fase_dormir() != "":
        depois = " — o filho está dormindo, come quando acordar"
    elif not _prato_perto_da_cadeira(prato_id):
        depois = " — prato longe da cadeira dele, aproxima " \
            + "pra ele vir"
    elif _cadeira_filho_alcancavel():
        depois = " — o filho vem sentar"
    else:
        depois = " — a cadeira dele está bloqueada agora, " \
            + "libera a aproximação pra ele vir"
    var nota_prato := ""
    if prato["dono"] == "filho" \
            and String(prato.get("receita", "")) \
                == RECEITA_PREFERIDA:
        nota_prato = " — a preferida dele!"
    elif _eh_domingo() and String(prato.get(
            "receita", "")) == "panelada_domingo":
        nota_prato = " — janta de domingo"
    aviso.emit("Servido no %s: %s (%s)%s%s" % [
        prato["rotulo"], prato["prato_nome"],
        prato["estado"], nota_prato, depois])
    serviu.emit(prato_id, prato["estado"])
    if int(comida["porcoes"]) <= 0:
        # comida consumida some da vista nos dois caminhos
        # (Correcao C4): panela fica suja na mao; pote do
        # micro some e a mao fica livre. Fase E: o item NAO
        # e apagado -- fica escondido como "consumida" p/ o
        # save anterior a refeicao poder restaura-lo ao
        # carregar na mesma sessao (sem duplicar nem sumir).
        # Panela com varios ingredientes: todos consomem
        # juntos nas 2 porcoes.
        var consumidas: Array = _conteudos_de(
            _carregando) \
            if _eh_recipiente(item) else [_carregando]
        if _eh_recipiente(item):
            item["comida_id"] = ""
            item["conteudos"] = []
            item["suja"] = true
        else:
            _carregando = ""
        for comida_id in consumidas:
            if not _itens.has(comida_id):
                continue
            var consumida: Dictionary = _itens[comida_id]
            consumida["estado"] = "vazia"
            var no_comida: Node3D = consumida["no"]
            if no_comida.get_parent() != self:
                no_comida.get_parent().remove_child(no_comida)
                add_child(no_comida)
            no_comida.visible = false
            no_comida.scale = Vector3.ONE
            (consumida["forma"] as CollisionShape3D) \
                .disabled = true
            consumida["local"] = "consumida"
        if _eh_recipiente(item):
            _atualizar_conteudo_recipiente(_carregando)
    elif _eh_recipiente(item):
        _atualizar_conteudo_recipiente(_carregando)
    if prato["dono"] == "filho":
        _chamar_filho_pra_comer()
    return true


## Correcao C1: a necessidade de chamar deriva do prato
## servido valido (na mesa, perto da cadeira), nao de uma
## flag permanente. Se ele nao esta sentado na cadeira nem
## andando/subindo pra ela, rechama -- cobre caminho
## bloqueado/desistencia, mae pegou e devolveu o prato e
## mae deitou (filho dormindo nao e chamado; ao acordar, a
## rechamada pega). Prato na mao/longe nao chama.
func _chamar_filho_pra_comer() -> void:
    var filho = _main._filho
    if filho == null or not filho.ativo \
            or filho.esta_dormindo() \
            or filho.fase_dormir() != "":
        return
    if not _prato_servido_valido("prato_filho"):
        return
    if filho.sentado_em == CADEIRA_FILHO:
        return
    if filho.has_method("assento_alvo") \
            and filho.assento_alvo() == CADEIRA_FILHO \
            and filho.fase_sentar() in ["andando", "subindo"]:
        return  # ja esta a caminho de verdade
    if filho.has_method("sentar_em"):
        filho.sentar_em(CADEIRA_FILHO, 30.0)


func _processar_comer(delta: float) -> void:
    # mae: sentada na cadeira dela com prato servido na mesa
    if _itens.has("prato_mae"):
        var prato_mae: Dictionary = _itens["prato_mae"]
        var comendo_mae: bool = _main._sentado_em == CADEIRA_MAE \
            and _prato_servido_valido("prato_mae")
        if comendo_mae and not _mae_comendo:
            _mae_comendo = true
            _jogador.set_expressao(&"feliz")
        elif not comendo_mae:
            _mae_comendo = false
        if comendo_mae:
            prato_mae["progresso"] = float(prato_mae["progresso"]) \
                + delta / TEMPO_COMER_MAE
            _atualizar_conteudo_prato("prato_mae")
            if float(prato_mae["progresso"]) >= 1.0:
                prato_mae["estado"] = "sujo"
                prato_mae["progresso"] = 0.0
                _atualizar_conteudo_prato("prato_mae")
                aviso.emit("Mãe terminou de comer — prato sujo vai pra pia")
                comeu.emit("mae")
    # filho: chamado quando o prato dele e servido; progresso
    # so conta sentado na cadeira dele (levantar no meio fica)
    if _itens.has("prato_filho"):
        var prato_filho: Dictionary = _itens["prato_filho"]
        var servido := _prato_servido_valido("prato_filho")
        if servido:
            _filho_rechamar -= delta
            if _filho_rechamar <= 0.0:
                _filho_rechamar = 2.0
                _chamar_filho_pra_comer()
        if servido and _main._filho.sentado_em == CADEIRA_FILHO:
            prato_filho["progresso"] = \
                float(prato_filho["progresso"]) \
                + delta / TEMPO_COMER_FILHO
            _atualizar_conteudo_prato("prato_filho")
            if float(prato_filho["progresso"]) >= 1.0:
                var estado_antes := String(
                    prato_filho["estado"])
                prato_filho["estado"] = "sujo"
                prato_filho["progresso"] = 0.0
                _atualizar_conteudo_prato("prato_filho")
                _main._filho.set_expressao(&"rindo")
                if _main._filho.has_method("encerrar_sentar"):
                    _main._filho.encerrar_sentar()
                # K45 fatia C: preferida dele conta como
                # atencao (K17, 1x/dia anti-farm) e ele pede
                # de novo; passada do ponto nao conta (ele
                # come, mas nao e a preferida bem feita)
                var preferida := estado_antes == "pronta" \
                    and String(prato_filho.get(
                        "receita", "")) == RECEITA_PREFERIDA
                var logica = _main.get("_logica")
                var dia_hoje := int(logica.get("dia")) \
                    if logica else 0
                if preferida and dia_hoje > 0 \
                        and _preferida_dia != dia_hoje \
                        and logica.has_method(
                            "registrar_atencao_filho"):
                    _preferida_dia = dia_hoje
                    logica.registrar_atencao_filho(
                        ATENCAO_PREFERIDA, "comida_preferida")
                    aviso.emit("Ele adorou a %s — \"de novo amanhã, mãe!\" Prato sujo vai pra pia"
                        % String(prato_filho.get(
                            "prato_nome", "omelete")))
                else:
                    aviso.emit("Filho terminou de comer — prato sujo vai pra pia")
                comeu.emit("filho")
    # filho e o suco: copo dele com suco na mesa, perto da
    # cadeira, chama igual ao prato; bebe sentado (~4 s,
    # progresso fica se levantar). Copo fica sujo na mesa.
    if _suco_filho_valido():
        _filho_rechamar -= delta
        if _filho_rechamar <= 0.0:
            _filho_rechamar = 2.0
            _chamar_filho_pra_suco()
        if _main._filho.sentado_em == CADEIRA_FILHO:
            var copo_filho: Dictionary = _itens["copo_filho"]
            copo_filho["progresso"] = \
                float(copo_filho["progresso"]) + delta / 4.0
            if float(copo_filho["progresso"]) >= 1.0:
                copo_filho["suco"] = false
                copo_filho["progresso"] = 0.0
                copo_filho["estado"] = "sujo"
                _atualizar_conteudo_copo("copo_filho")
                _main._filho.set_expressao(&"rindo")
                aviso.emit("Filho bebeu o suco — copo sujo vai pra pia")
                suco_bebido.emit("filho")


func _ao_gato_desistiu() -> void:
    aviso.emit("O gato não conseguiu chegar — porta fechada; "
        + "a tigela continua cheia e ele volta quando abrir")

func _ao_gato_comeu() -> void:
    _main._fase_a.definir_tigela_gato(false)
    if _itens.has("racao"):
        _itens["racao"]["local"] = "pote"
        _itens["racao"]["estado"] = "no_pote"
    aviso.emit("O gato comeu e voltou pra ronda — tigela vazia")
    gato_comeu.emit()


# ---------- foto/teste: colocar direto (sem fantasma) ----------

## Coloca direto num local (screenshot e encenacao; o jogo
## normal usa o fantasma com E de verdade).
func colocar_em(id: String, local: String,
        posicao: Vector3) -> bool:
    if not _itens.has(id):
        return false
    if _carregando != id and not pegar(id):
        return false
    _fantasma_local = local
    _fantasma_pos = posicao
    _fantasma_valido = true
    _fantasma_motivo = ""
    return _colocar_no_fantasma()


## Encenacao das vistas fase_c_* (main.gd chama).
func preparar_foto(vista: String) -> void:
    _main._montar_layout_video()
    match vista:
        "fase_c_bancada":
            _main._cozinha.alternar(PORTA_GELADEIRA, true)
            _main._cozinha.alternar(PORTAS_BAIXO[0], true)
            colocar_em("proteina", "bancada",
                Vector3(2.45, 0.97, -5.58))
            colocar_em("panela_guardada", "bancada",
                Vector3(2.70, 0.97, -5.58))
        "k45_receita":
            # K45: omelete pronta na panela, pratos na mesa
            # e panela na mao -- servir a um E de distancia
            # (main congela o gesto de servir em 3a pessoa)
            colocar_em("panela_guardada", "bancada",
                Vector3(2.45, 0.97, -5.58))
            pegar("legume")
            _colocar_na_panela("legume")
            pegar("ovo")
            _colocar_na_panela("ovo")
            colocar_em("panela_guardada", "fogao", BOCAS[1])
            avancar_tempo(TEMPOS["fogao"][0] + 1.0)
            var mesa_foto: Node3D = _main._pecas[
                "mesa_jantar"]["no"]
            for prato_id in ["prato_mae", "prato_filho"]:
                _itens[prato_id]["estado"] = "limpo"
                colocar_em(prato_id, "mesa",
                    mesa_foto.global_transform
                    * LUGARES[prato_id])
            pegar("panela_guardada")
        "fase_c_fogao":
            pegar("proteina")
            _colocar_na_panela("proteina")
            colocar_em("panela_guardada", "fogao", BOCAS[1])
            avancar_tempo(TEMPOS["fogao"][0] + 1.0)
            for id in LUGARES:
                var mesa: Node3D = _main._pecas["mesa_jantar"]["no"]
                colocar_em(id, "mesa",
                    mesa.global_transform * LUGARES[id])
        "fase_c_mesa_gato":
            preparar_foto("fase_c_fogao")
            pegar("panela_guardada")
            _servir("prato_mae")
            _servir("prato_filho")
            colocar_em("panela_guardada", "bancada",
                Vector3(2.70, 0.97, -5.58))
            pegar("racao")
            var tigela: Node3D = _main._fase_a \
                .item("tigela_gato")["no"]
            _fantasma_local = "tigela_gato"
            _fantasma_pos = tigela.global_position \
                + Vector3(0.0, 0.06, 0.0)
            _fantasma_valido = true
            _colocar_no_fantasma()
        "fase_c_comendo":
            preparar_foto("fase_c_mesa_gato")
        "ajuste4_trio":
            # trio na bancada norte: caixa, acucar e xicara
            # com cafe na fileira da frente
            var xicara_trio: Dictionary = _itens["xicara_mae"]
            xicara_trio["estado"] = "limpo"
            xicara_trio["cafe"] = "po_acucar"
            _atualizar_conteudo_copo("xicara_mae")
            colocar_em("xicara_mae", "bancada",
                Vector3(3.14, 0.97, -5.42))
        "ajuste4_micro", "ajuste4_pronto":
            var xicara_micro: Dictionary = \
                _itens["xicara_mae"]
            xicara_micro["estado"] = "limpo"
            xicara_micro["cafe"] = "pronto" \
                if vista == "ajuste4_pronto" else "po_acucar"
            xicara_micro["tempo_cafe"] = TEMPO_CAFE_MICRO \
                if vista == "ajuste4_pronto" else 0.0
            _atualizar_conteudo_copo("xicara_mae")
            var micro_no: Node3D = _main._pecas[
                "microondas"]["no"]
            colocar_em("xicara_mae", "microondas",
                micro_no.global_transform
                * Vector3(-0.075, 0.045, -0.01))
        "ajuste4_bebendo":
            var xicara_beber: Dictionary = \
                _itens["xicara_mae"]
            xicara_beber["estado"] = "limpo"
            xicara_beber["cafe"] = "pronto"
            _atualizar_conteudo_copo("xicara_mae")
            pegar("xicara_mae")
        "ajuste5_pia_copo", "ajuste5_banheiro":
            # Ajuste 5: copo limpo e vazio na mao (na pia da
            # cozinha o T bebe; no banheiro, nenhum T de beber)
            var copo_agua: Dictionary = _itens["copo_mae"]
            copo_agua["estado"] = "limpo"
            copo_agua["cafe"] = ""
            copo_agua["suco"] = false
            _atualizar_conteudo_copo("copo_mae")
            pegar("copo_mae")
        "c3_forma_bolo":
            # Lista 6 C3: forma na bancada com bolo pronto,
            # despensa no canto atras (foto do agente B)
            colocar_em("forma_guardada", "bancada",
                Vector3(2.55, 0.97, -5.58))
            for ingrediente in ["farinha_trigo", "ovo",
                    "leite", "pote_acucar", "fermento"]:
                pegar(ingrediente)
                _colocar_no_recipiente(ingrediente,
                    "forma_guardada")
                if _carregando != "":
                    devolver()
            _itens["farinha_trigo"]["estado"] = "pronta"
            _sincronizar_conteudos_de("forma_guardada")
            _atualizar_conteudo_recipiente(
                "forma_guardada")
        "ajuste5_pia_sem_copo":
            # Ajuste 5: maos vazias na pia (prompt ensina)
            if _carregando != "":
                devolver()


## Peso p/ teste: itens adotados/criados e triangulos novos
## (conteudos, racao, talheres, brilhos -- o resto ja existia).
func medidas() -> Dictionary:
    var tris := 0
    var raizes: Array = []
    for id in _itens:
        var conteudo = _itens[id]["conteudo"]
        if conteudo is Dictionary and not conteudo.is_empty():
            raizes.append(conteudo["raiz"])
    if _itens.has("racao"):
        raizes.append(_itens["racao"]["no"])
    for id in ["caixa_cafe", "pote_acucar"]:
        if _itens.has(id):
            raizes.append(_itens[id]["no"])
    for dados in DESPENSA_C3:  # pacotes novos da Lista 6
        if _itens.has(dados[0]):
            raizes.append(_itens[dados[0]]["no"])
    for id in ["talher_mae", "talher_filho"]:
        if _itens.has(id):
            raizes.append(_itens[id]["no"])
    raizes.append_array([_boca_glow, _forno_glow, _micro_glow])
    for raiz in raizes:
        if raiz == null or not is_instance_valid(raiz):
            continue
        var pilha: Array = [raiz]
        while not pilha.is_empty():
            var no: Node = pilha.pop_back()
            if no is MeshInstance3D and (no as MeshInstance3D).mesh:
                var mi := no as MeshInstance3D
                for s in mi.mesh.get_surface_count():
                    var arr := mi.mesh.surface_get_arrays(s)
                    var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
                    var verts: PackedVector3Array = \
                        arr[Mesh.ARRAY_VERTEX]
                    tris += (idx.size() if idx.size() > 0
                        else verts.size()) / 3
            pilha.append_array(no.get_children())
    return {"itens": _itens.size(), "triangulos_novos": tris}

# ---------- Fase E: estado p/ save da campanha ----------
## Todos os itens da rotina: local, estado da comida
## (crua/cozinhando/pronta/passada + tempo no calor, entao
## cozinhar em andamento continua de onde parou), porcoes,
## panela suja/com comida, prato servido/progresso de comer,
## posicao/escala/visibilidade. Item na mao nao salva (o
## save recusa de maos ocupadas); aplicar nunca duplica:
## os nos sao os mesmos, so mudam de pai/posicao.
func estado_save() -> Dictionary:
    var itens := {}
    for id in _itens:
        var item: Dictionary = _itens[id]
        var no: Node3D = item["no"]
        itens[id] = {
            "local": String(item["local"]),
            "estado": String(item["estado"]),
            "porcoes": int(item["porcoes"]),
            "tempo": float(item["tempo"]),
            "comida_id": String(item["comida_id"]),
            "suja": bool(item["suja"]),
            "progresso": float(item["progresso"]),
            "pos": [no.global_position.x,
                no.global_position.y, no.global_position.z],
            "yaw": no.global_rotation.y,
            "escala": no.scale.x,
            "visivel": no.visible,
            "forma_desligada":
                (item["forma"] as CollisionShape3D).disabled,
            # Ajuste 4: cafe na xicara persiste (sem
            # duplicar: mesmo no, so o estado volta); save
            # antigo sem as chaves carrega com cafe vazio,
            # e cafe no copo de save antigo volta no copo
            # (legado termina o fluxo, nao quebra)
            "cafe": String(item.get("cafe", "")),
            "tempo_cafe": float(item.get("tempo_cafe", 0.0)),
            "suco": bool(item.get("suco", false)),
            # panela: ingredientes dentro (save antigo so
            # tinha comida_id, que continua sendo o 1o)
            "conteudos": (item.get("conteudos", []) as Array)
                .duplicate(),
            # K45: receita/nome do prato servido (save antigo
            # sem as chaves = sem receita, nao quebra)
            "receita": String(item.get("receita", "")),
            "prato_nome": String(item.get("prato_nome", ""))}
    return {"itens": itens, "preferida_dia": _preferida_dia}


## Volta os itens ao estado do setup (teste/suite: o validar
## roda receitas K45 antes da Fase C e a poluição vazava --
## cascata da auditoria 2026-12-29 na suite completa).
func resetar_estado_inicial() -> void:
    if not _estado_inicial.is_empty():
        aplicar_estado_save(_estado_inicial.duplicate(true))


func aplicar_estado_save(dados: Dictionary) -> void:
    _carregando = ""
    _fantasma_valido = false
    _mae_comendo = false
    _filho_rechamar = 0.0
    _som_cozinhando = false
    _som_micro = false
    Audio.cozinhando(false)
    Audio.microondas_funcionando(false)
    if _boca_glow:
        _boca_glow.visible = false
    if _forno_glow:
        _forno_glow.visible = false
    if _micro_glow:
        _micro_glow.visible = false
    _preferida_dia = int(dados.get("preferida_dia", 0))
    var salvos: Dictionary = dados.get("itens", {})
    # recipientes primeiro: a comida dentro e filha do no
    var ordem: Array = salvos.keys()
    ordem.sort_custom(func(a, b):
        return String(a) in RECIPIENTES_C3 \
            and String(b) not in RECIPIENTES_C3)
    for id in ordem:
        if not _itens.has(id):
            continue
        var salvo: Dictionary = salvos[id]
        var item: Dictionary = _itens[id]
        var no: Node3D = item["no"]
        var local := String(salvo.get("local", ""))
        var local_salvo := local
        if local == "mao":
            local = "bancada"  # nao deveria salvar na mao
        if item["tipo"] == "ingrediente_cafe" \
                and local_salvo not in ["bancada", "mesa"]:
            # K44: caixa/pote fora da bancada/mesa (save
            # antigo ou mao) voltam pro lugar do trio
            local = "bancada"
            salvo = salvo.duplicate()
            var origem_pos: Vector3 = \
                (item["origem_transform"] as Transform3D).origin
            if item["origem_pai"] is Node3D:
                origem_pos = (item["origem_pai"] as Node3D) \
                    .global_transform * origem_pos
            salvo["pos"] = [origem_pos.x, origem_pos.y,
                origem_pos.z]
            salvo["yaw"] = 0.0
            salvo["visivel"] = true
            salvo["forma_desligada"] = false
        item["local"] = local
        item["estado"] = String(salvo.get("estado",
            item["estado"]))
        item["porcoes"] = int(salvo.get("porcoes",
            item["porcoes"]))
        item["tempo"] = float(salvo.get("tempo", 0.0))
        item["comida_id"] = String(salvo.get("comida_id", ""))
        item["suja"] = bool(salvo.get("suja", false))
        item["progresso"] = float(salvo.get("progresso", 0.0))
        item["cafe"] = String(salvo.get("cafe", ""))
        item["tempo_cafe"] = float(salvo.get("tempo_cafe", 0.0))
        item["suco"] = bool(salvo.get("suco", false))
        var conteudos_salvos: Array = salvo.get(
            "conteudos", [])
        item["conteudos"] = conteudos_salvos.duplicate() \
            if not conteudos_salvos.is_empty() else \
            ([item["comida_id"]]
            if item["comida_id"] != "" else [])
        item["receita"] = String(salvo.get("receita", ""))
        item["prato_nome"] = String(salvo.get("prato_nome", ""))
        _overlay(no, null)
        if local in ["geladeira", "freezer", "armario_baixo",
                "armario_alto"]:
            var pai: Node = item["origem_pai"]
            if no.get_parent() != pai:
                no.get_parent().remove_child(no)
                pai.add_child(no)
            no.transform = item["origem_transform"]
        elif local in ["panela", "forma", "tigela"]:
            var recipiente_id := String({
                "panela": "panela_guardada",
                "forma": "forma_guardada",
                "tigela": "tigela_guardada"}[local])
            var recipiente_no: Node3D = \
                _itens[recipiente_id]["no"] \
                if _itens.has(recipiente_id) else self
            if no.get_parent() != recipiente_no:
                no.get_parent().remove_child(no)
                recipiente_no.add_child(no)
            no.position = Vector3(0.0, 0.045, 0.0)
            no.rotation = Vector3.ZERO
            no.scale = Vector3.ONE * 0.55
        elif local in ["pote", "tigela_gato"]:
            if no.get_parent() != self:
                no.get_parent().remove_child(no)
                add_child(no)
            no.visible = false
        else:
            var pai2: Node = self
            if local == "mesa" and _main._pecas.has(
                    "mesa_jantar"):
                pai2 = _main._pecas["mesa_jantar"]["no"]
            if no.get_parent() != pai2:
                no.get_parent().remove_child(no)
                pai2.add_child(no)
            var pos: Array = salvo.get("pos",
                [0.0, 0.0, 0.0])
            no.global_position = Vector3(float(pos[0]),
                float(pos[1]), float(pos[2]))
            no.global_rotation = Vector3(0.0,
                float(salvo.get("yaw", 0.0)), 0.0)
            no.scale = Vector3.ONE * float(
                salvo.get("escala", 1.0))
        if local not in ["pote", "tigela_gato", "panela",
                "forma", "tigela"]:
            no.visible = bool(salvo.get("visivel", true))
        elif local in ["panela", "forma", "tigela"]:
            no.visible = false
        (item["forma"] as CollisionShape3D).disabled = bool(
            salvo.get("forma_desligada", false))
    _atualizar_conteudo_panela()
    _atualizar_conteudo_recipiente("forma_guardada")
    _atualizar_conteudo_recipiente("tigela_guardada")
    _atualizar_conteudo_prato("prato_mae")
    _atualizar_conteudo_prato("prato_filho")
    _atualizar_conteudo_copo("copo_mae")
    _atualizar_conteudo_copo("copo_filho")
    _atualizar_conteudo_copo("xicara_mae")
    _atualizar_conteudo_copo("xicara_filho")
