extends Node3D
## Camada de bracos procedural (item 2, Lukas 2026-12-27:
## "animacoes de segurar as coisas e levantar o braco pra
## alcancar as coisas", mae e filho).
##
## Por que procedural e nao animacao nova no GLB: a
## AnimationTree atual e corpo inteiro (acao substitui pernas
## e mover cancela), entao "segurar andando" nao cabe nela
## sem camada de tronco; e regerar mae/filho.glb reexporta
## biblioteca+surfaces inteiras. Aqui um no filho do
## Skeleton3D com process_priority 100 roda DEPOIS da arvore
## (prioridade 0) e sobrepoe so os bracos (IK de dois
## ossos mirando alvos no espaco do modelo, frente +Z), com
## peso 0..1 entrando/saindo suave (~0,25 s, mesmo tempo dos
## props). Pernas/tronco continuam da animacao: ela anda,
## corre e gira segurando; parado respira. Zero asset novo,
## zero credito, custo = 2 cadeias de 3 ossos por personagem.
##
## Poses (nome -> alvo da mao no espaco do modelo):
##   mae:   segurar_uma_mao (copo/prato/controle/livro/
##          brinquedo), segurar_celular (HUD em 3a pessoa),
##          segurar_duas_maos (panela/movel/caixa),
##          segurar_colo (maos embaixo do filho, apoiando),
##          alcancar_alto (armario alto: so o braco nao passa
##          da cabeca -- ombro 1,12 + braco 0,35 = teto do
##          pulso ~1,47 < topo da cabeca 1,58 -- entao o
##          CORPO ajuda: ponta do pe contida, coluna
##          esticando e inclinando p/ longe do braco,
##          clavicula subindo; ver CORPO_MAE. Pulso e dedos
##          acima da cabeca mesmo ela subindo junto)
##   filho: segurar_uma_mao, segurar_duas_maos (brinquedo na
##          frente, casa com posicao_frente dele),
##          alcancar_alto (pedindo brinquedo/objeto),
##          pedir_colo (dois bracos pra cima, pulando leve),
##          colo (de frente p/ ela: maos no peito/ombro dela
##          e pernas dobradas abracando a cintura -- camada
##          de corpo do colo, ver COLO_FILHO)
## alcancar_alto tambem toca one-shot (tocar_alcancar): sobe,
## segura ~0,35 s no alto (janela de pegar/devolver) e desce,
## por cima da pose segurada que estiver ativa.
##
## comer_talher (mae e filho, item talher 2026-12-28): mao
## direita oscila prato -> boca em ciclo (spec "boca"/"ciclo"),
## esquerda apoia na mesa; quem liga e o props_mao.gd lendo a
## refeicao da cozinha_rotina, via definir_pose_externa --
## pose externa renovavel que vence o definir_pose de contexto
## que player/filho chamam todo frame, sem editar os dois.
## varrer (mae, vassoura): duas maos baixas a frente com
## balanco lateral sincronizado (spec "balanco"), idem externa.
## teclar_pc (mae, K43): sentada na cadeira do escritorio,
## direita no mouse e esquerda no teclado, balanco miudo de
## digitar; vale segurada enquanto trabalha (contexto do
## player) e one-shot ao ligar o PC sentada (tocar_gesto,
## mesmo envelope do alcancar mas SEM a camada de corpo --
## sentada nao sobe na ponta do pe).
## K45 (maos na cozinha): despejar_cozinha / servir_cozinha /
## mexer_panela sao gestos one-shot (tocar_gesto via
## player.gesto_cozinha) sobre a pose segurada -- a mao que
## segura e a que age, sem mao flutuante nem malha nova.
## despejar: direita estende e inclina (dedos p/ baixo/frente,
## palma virando) e a esquerda apoia o recipiente; servir:
## as duas inclinam juntas (panela de duas maos); mexer:
## direita em elipse miuda (balanco x/z ja existente, o mesmo
## do varrer) sobre a panela/pia e esquerda apoiando a borda.
##
## (SkeletonModifier3D foi descartado: o callback dele so
## dispara na atualizacao p/ desenho -- headless nao roda e o
## prop na mao leria o osso antes da pose. No comum com
## prioridade alta e deterministico e testavel na suite.)
##
## Quem manda: player.gd/filho_npc.gd leem o contexto
## (carregando, colo, demanda) e chamam definir_pose; acao de
## corpo inteiro (sentar nao, preparar/telefone/gesto sim)
## suprime a camada via definir_suprimido -- precedencia:
## telefone/colo > segurar > gesto, sem pop nos dois sentidos.

const VELOCIDADE_PESO := 5.0    # /s: entra/sai em ~0,25 s
const VELOCIDADE_ALVO := 9.0    # /s: alvo desliza entre poses

## Colo real (logica_dia posiciona, foto encena igual -- uma
## fonte so, senao a foto prova outra pose): filho de frente
## p/ mae, encostado no tronco dela. Era 0,42 a frente e
## +0,62 de altura: vao entre os corpos, quadril dele a 1,17
## (peito dela) e maos dela atras dele (z 0,30 < centro
## 0,42) -- lia crianca flutuante empurrada, nao colo
## (veredito depois2, lateral). Agora 0,29 encosta o peito
## dele no dela e +0,48 poe o quadril dele a ~1,03 (cintura/
## barriga dela, cabeca dele ~10 cm acima da dela), onde os
## antebracos dela alcancam EMBAIXO do bumbum/coxas com
## cotovelo dobrado e as pernas dele dobram abracando a
## cintura dela (camada de corpo do colo, abaixo).
const COLO_DISTANCIA := 0.29
const COLO_ALTURA := 0.48

## Alvos medidos nos rigs (sonda 2026-12-27): mae topo da
## cabeca 1,58 m, ombro (+/-0,138, 1,119, z 0,054), braco
## total 0,351 m (teto do pulso ~1,47 m); filho topo 1,20 m,
## ombro (+/-0,114, 0,832), braco 0,277 m (teto ~1,11 m),
## quadril y 0,55. So ha osso de polegar (mae) e indicador:
## fechar dobra o indicador p/ cima/palma. Frente = +Z, direita
## em x negativo. dedos/dorso/polo sao direcoes no espaco do
## modelo: dedos = p/ onde os dedos apontam, dorso = costas
## da mao (palma p/ o lado oposto), polo = p/ onde o
## cotovelo aponta. fechar = dobra dos dedos (rad/junta).
const POSES_MAE := {
    # correcao pos-veredito visual 2026-12-27: segurar fecha
    # o indicador em volta do prop (fechar 0,7-0,75, dedos p/
    # dentro/cima, palma em concha); colo apoia EMBAIXO do
    # filho (ver COLO_DISTANCIA/ALTURA e segurar_colo);
    # alcancar vai ao teto do braco, quase sem frente (z
    # comia a altura e lia aceno na testa) e dedos abertos.
    &"segurar_uma_mao": {
        "direita": {"alvo": Vector3(-0.17, 0.94, 0.25),
            "dedos": Vector3(0.2, 0.3, 1.0),
            "dorso": Vector3(-0.3, -1.0, 0.05),
            "polo": Vector3(-0.5, -1.0, -0.55), "fechar": 0.75},
    },
    &"segurar_celular": {
        "direita": {"alvo": Vector3(-0.15, 1.07, 0.26),
            "dedos": Vector3(0.0, 1.0, 0.35),
            "dorso": Vector3(0.0, 0.2, -1.0),
            "polo": Vector3(-0.5, -1.0, -0.4), "fechar": 0.45},
    },
    &"segurar_duas_maos": {
        "direita": {"alvo": Vector3(-0.16, 0.94, 0.27),
            "dedos": Vector3(0.4, 0.25, 1.0),
            "dorso": Vector3(-0.3, -1.0, 0.05),
            "polo": Vector3(-0.7, -1.0, -0.5), "fechar": 0.7},
        "esquerda": {"alvo": Vector3(0.16, 0.94, 0.27),
            "dedos": Vector3(-0.4, 0.25, 1.0),
            "dorso": Vector3(0.3, -1.0, 0.05),
            "polo": Vector3(0.7, -1.0, -0.5), "fechar": 0.7},
    },
    # colo depois2: quadril dele a (z 0,30, y 1,03) com
    # COLO_DISTANCIA/ALTURA; mao embaixo do bumbum (z alem do
    # centro dele, y logo abaixo do quadril), palma p/ cima,
    # dedos p/ fora e p/ tras enrolando na coxa/bumbum --
    # antebraco vira a prateleira sob as coxas dele
    &"segurar_colo": {
        "direita": {"alvo": Vector3(-0.12, 0.95, 0.34),
            "dedos": Vector3(-0.85, 0.05, 0.35),
            "dorso": Vector3(-0.15, -1.0, 0.0),
            "polo": Vector3(-0.9, -0.85, -0.35),
            "fechar": 0.3},
        "esquerda": {"alvo": Vector3(0.12, 0.95, 0.34),
            "dedos": Vector3(0.85, 0.05, 0.35),
            "dorso": Vector3(0.15, -1.0, 0.0),
            "polo": Vector3(0.9, -0.85, -0.35),
            "fechar": 0.3},
    },
    # alvo acima do teto do braco de proposito: quem fecha
    # a conta e a elevacao do corpo (CORPO_MAE); o IK clampa
    # em 99,5% da extensao, cotovelo quase reto
    &"alcancar_alto": {
        "direita": {"alvo": Vector3(-0.14, 1.74, 0.06),
            "dedos": Vector3(0.0, 1.0, 0.10),
            "dorso": Vector3(0.0, 0.18, -1.0),
            "polo": Vector3(-0.8, -0.15, -0.55), "fechar": 0.0},
    },
    # comer sentada: prato a ~0,48 a frente da origem (mesa
    # 0,79), alem do alcance reto -- alvo no bordo do prato
    # (z 0,34, y logo acima do tampo) e o garfo estende o
    # resto; boca sentada ~1,04. Esquerda apoia no tampo.
    &"comer_talher": {
        "direita": {"alvo": Vector3(-0.13, 0.84, 0.34),
            "boca": Vector3(-0.09, 1.04, 0.17), "ciclo": 2.4,
            "dedos": Vector3(0.15, 0.45, 1.0),
            "dorso": Vector3(-0.25, -1.0, 0.10),
            "polo": Vector3(-0.55, -1.0, -0.45), "fechar": 0.8},
        "esquerda": {"alvo": Vector3(0.21, 0.80, 0.30),
            "dedos": Vector3(-0.15, 0.05, 1.0),
            "dorso": Vector3(0.15, -1.0, 0.0),
            "polo": Vector3(0.65, -1.0, -0.45), "fechar": 0.25},
    },
    # K43 teclar_pc: alvos medidos sentada na cadeira do
    # escritorio (origem y 0,205, ombro y ~0,81, maos no colo
    # y ~0,60/z 0,19; tampo da escrivaninha y modelo 0,565,
    # borda z 0,38, mouse (-0,14, 0,58, 0,43) e teclado
    # centrado em (0,20, 0,57, 0,42) -- o PC fica a esquerda
    # dela e o mouse a direita). Pulso em z 0,32/y 0,63 fica
    # antes da borda e acima do tampo, dedos estendem sobre
    # mouse/teclas: alcanca sem atravessar a mesa e sem
    # cotovelo travado no limite do braco (0,35). Palma p/
    # baixo (dorso p/ cima), dedos p/ frente e p/ baixo.
    &"teclar_pc": {
        "direita": {"alvo": Vector3(-0.14, 0.64, 0.32),
            "balanco": 0.012,
            "dedos": Vector3(0.0, -0.05, 1.0),
            "dorso": Vector3(0.0, 1.0, 0.05),
            "polo": Vector3(-0.55, -1.0, -0.35),
            "fechar": 0.35},
        "esquerda": {"alvo": Vector3(0.13, 0.64, 0.32),
            "balanco": 0.012,
            "dedos": Vector3(0.0, -0.05, 1.0),
            "dorso": Vector3(0.0, 1.0, 0.05),
            "polo": Vector3(0.55, -1.0, -0.35),
            "fechar": 0.30},
    },
    # varrer: direita embaixo no cabo, esquerda acima; as
    # duas balancam juntas (mesmo "balanco", mesma fase)
    &"varrer": {
        "direita": {"alvo": Vector3(-0.16, 0.72, 0.34),
            "balanco": 0.13,
            "dedos": Vector3(0.3, -0.4, 1.0),
            "dorso": Vector3(-0.4, -0.8, -0.3),
            "polo": Vector3(-0.6, -1.0, -0.4), "fechar": 0.8},
        "esquerda": {"alvo": Vector3(0.10, 0.92, 0.28),
            "balanco": 0.13,
            "dedos": Vector3(-0.3, -0.4, 1.0),
            "dorso": Vector3(0.4, -0.8, -0.3),
            "polo": Vector3(0.6, -1.0, -0.4), "fechar": 0.8},
    },
    # K45 despejar: mao direita (a que segura o ingrediente/
    # caixa/garrafa) avanca p/ frente do corpo e inclina --
    # dedos p/ baixo e dorso p/ cima leem o virar do pote
    # sobre a xicara/copo/panela; esquerda apoia baixo, como
    # quem segura a borda do recipiente. Alvos dentro do
    # alcance reto do braco (ombro y 1,12, braco 0,35):
    # distancia ombro->pulso ~0,30, cotovelo dobrado.
    &"despejar_cozinha": {
        "direita": {"alvo": Vector3(-0.15, 1.04, 0.34),
            "dedos": Vector3(0.10, -0.55, 1.0),
            "dorso": Vector3(-0.20, 0.85, -0.30),
            "polo": Vector3(-0.55, -1.0, -0.45),
            "fechar": 0.70},
        "esquerda": {"alvo": Vector3(0.17, 0.92, 0.28),
            "dedos": Vector3(-0.30, 0.20, 1.0),
            "dorso": Vector3(0.30, -1.0, 0.05),
            "polo": Vector3(0.65, -1.0, -0.45),
            "fechar": 0.45},
    },
    # K45 servir: panela de duas maos inclinando sobre o
    # prato -- as duas avancam e viram juntas, simetricas
    &"servir_cozinha": {
        "direita": {"alvo": Vector3(-0.17, 1.00, 0.35),
            "dedos": Vector3(0.25, -0.45, 1.0),
            "dorso": Vector3(-0.30, 0.85, -0.25),
            "polo": Vector3(-0.65, -1.0, -0.45),
            "fechar": 0.70},
        "esquerda": {"alvo": Vector3(0.17, 1.00, 0.35),
            "dedos": Vector3(-0.25, -0.45, 1.0),
            "dorso": Vector3(0.30, 0.85, -0.25),
            "polo": Vector3(0.65, -1.0, -0.45),
            "fechar": 0.70},
    },
    # K45 mexer: direita gira em elipse miuda sobre a panela
    # no fogao (balanco 0,055 em x + cos em z = circulo de
    # colher, sem spec nova) e esquerda apoia a borda; o
    # mesmo gesto le esfregar ao lavar a panela na pia
    &"mexer_panela": {
        "direita": {"alvo": Vector3(-0.10, 1.00, 0.35),
            "balanco": 0.055,
            "dedos": Vector3(0.0, -0.70, 0.70),
            "dorso": Vector3(0.0, 0.70, 0.70),
            "polo": Vector3(-0.55, -1.0, -0.45),
            "fechar": 0.80},
        "esquerda": {"alvo": Vector3(0.18, 0.94, 0.30),
            "dedos": Vector3(-0.30, 0.20, 1.0),
            "dorso": Vector3(0.30, -1.0, 0.05),
            "polo": Vector3(0.65, -1.0, -0.45),
            "fechar": 0.45},
    },
    # Lista 7 (banheiro): poses externas renovaveis do
    # banheiro_rotina.gd, mesmo desenho do comer/varrer --
    # a mao que age e a dela, em 1a pessoa o braco entra no
    # quadro pela operacao (B0) sem malha nova.
    # escovar: direita sobe da pia p/ boca em ciclo curto
    # (spec boca/ciclo do comer_talher) com balanco miudo
    # de escova; esquerda apoia a bancada.
    &"escovar_dentes": {
        "direita": {"alvo": Vector3(-0.11, 1.02, 0.30),
            "boca": Vector3(-0.07, 1.36, 0.17), "ciclo": 1.1,
            "balanco": 0.018,
            "dedos": Vector3(0.10, 0.55, 0.85),
            "dorso": Vector3(-0.20, -1.0, 0.10),
            "polo": Vector3(-0.55, -1.0, -0.45),
            "fechar": 0.80},
        "esquerda": {"alvo": Vector3(0.19, 0.92, 0.30),
            "dedos": Vector3(-0.15, 0.05, 1.0),
            "dorso": Vector3(0.15, -1.0, 0.0),
            "polo": Vector3(0.65, -1.0, -0.45),
            "fechar": 0.25},
    },
    # lavar o rosto/maos: as duas maos sobem ao rosto em
    # concha, balanco miudo sincronizado (mesma fase)
    &"lavar_rosto": {
        "direita": {"alvo": Vector3(-0.10, 1.30, 0.20),
            "balanco": 0.02,
            "dedos": Vector3(0.25, 0.85, 0.45),
            "dorso": Vector3(-0.30, -0.55, 0.80),
            "polo": Vector3(-0.65, -1.0, -0.35),
            "fechar": 0.35},
        "esquerda": {"alvo": Vector3(0.10, 1.30, 0.20),
            "balanco": 0.02,
            "dedos": Vector3(-0.25, 0.85, 0.45),
            "dorso": Vector3(0.30, -0.55, 0.80),
            "polo": Vector3(0.65, -1.0, -0.35),
            "fechar": 0.35},
    },
    # ensaboar (ela ou ele): direita esfrega em elipse
    # (balanco do mexer) na altura do peito/ombro, esquerda
    # apoia; com sabonete na mao le passar o sabonete
    &"ensaboar": {
        "direita": {"alvo": Vector3(-0.08, 1.08, 0.30),
            "balanco": 0.05,
            "dedos": Vector3(0.0, -0.35, 0.95),
            "dorso": Vector3(0.0, 0.95, 0.35),
            "polo": Vector3(-0.55, -1.0, -0.45),
            "fechar": 0.55},
        "esquerda": {"alvo": Vector3(0.17, 0.96, 0.28),
            "dedos": Vector3(-0.30, 0.20, 1.0),
            "dorso": Vector3(0.30, -1.0, 0.05),
            "polo": Vector3(0.65, -1.0, -0.45),
            "fechar": 0.45},
    },
    # enxugar com a toalha: duas maos baixas a frente
    # esfregando em balanco largo e lento (toalha entre
    # elas), sem spec nova
    &"enxugar_toalha": {
        "direita": {"alvo": Vector3(-0.14, 0.98, 0.32),
            "balanco": 0.07,
            "dedos": Vector3(0.30, -0.25, 1.0),
            "dorso": Vector3(-0.35, -0.90, -0.10),
            "polo": Vector3(-0.60, -1.0, -0.45),
            "fechar": 0.65},
        "esquerda": {"alvo": Vector3(0.14, 0.98, 0.32),
            "balanco": 0.07,
            "dedos": Vector3(-0.30, -0.25, 1.0),
            "dorso": Vector3(0.35, -0.90, -0.10),
            "polo": Vector3(0.60, -1.0, -0.45),
            "fechar": 0.65},
    },
}
const POSES_FILHO := {
    # idem: segurar sobe p/ barriga/peito (era quadril, lia
    # pinca) e fecha em volta do brinquedo; alcancar no teto
    # do braco, um braco so, acima do pedir_colo (0,97/1,01).
    &"segurar_uma_mao": {
        "direita": {"alvo": Vector3(-0.12, 0.70, 0.21),
            "dedos": Vector3(0.2, 0.3, 1.0),
            "dorso": Vector3(-0.3, -1.0, 0.05),
            "polo": Vector3(-0.5, -1.0, -0.55), "fechar": 0.75},
    },
    &"segurar_duas_maos": {
        "direita": {"alvo": Vector3(-0.10, 0.73, 0.22),
            "dedos": Vector3(0.4, 0.3, 1.0),
            "dorso": Vector3(-0.3, -1.0, 0.05),
            "polo": Vector3(-0.7, -1.0, -0.5), "fechar": 0.7},
        "esquerda": {"alvo": Vector3(0.10, 0.73, 0.22),
            "dedos": Vector3(-0.4, 0.3, 1.0),
            "dorso": Vector3(0.3, -1.0, 0.05),
            "polo": Vector3(0.7, -1.0, -0.5), "fechar": 0.7},
    },
    &"alcancar_alto": {
        "direita": {"alvo": Vector3(-0.13, 1.22, 0.06),
            "dedos": Vector3(0.0, 1.0, 0.2),
            "dorso": Vector3(0.0, 0.2, -1.0),
            "polo": Vector3(-0.8, -0.15, -0.55), "fechar": 0.1},
    },
    &"pedir_colo": {
        "direita": {"alvo": Vector3(-0.17, 1.01, 0.15),
            "dedos": Vector3(-0.25, 1.0, 0.35),
            "dorso": Vector3(0.0, 0.3, -1.0),
            "polo": Vector3(-0.8, -0.3, -0.6), "fechar": 0.05,
            "pulo": 0.028},
        "esquerda": {"alvo": Vector3(0.17, 1.01, 0.15),
            "dedos": Vector3(0.25, 1.0, 0.35),
            "dorso": Vector3(0.0, 0.3, -1.0),
            "polo": Vector3(0.8, -0.3, -0.6), "fechar": 0.05,
            "pulo": 0.028},
    },
    # colo depois2: ele de frente p/ ela a COLO_DISTANCIA;
    # maos no peito/ombro dela (mundo y ~1,18, z dela 0,14 =
    # local dele y 0,70, z 0,15), dedos p/ cima segurando no
    # sueter, nao bracos esticados p/ frente no vazio
    &"colo": {
        "direita": {"alvo": Vector3(-0.15, 0.70, 0.15),
            "dedos": Vector3(0.2, 0.55, 0.8),
            "dorso": Vector3(-0.7, 0.2, -0.6),
            "polo": Vector3(-0.85, -0.9, -0.25),
            "fechar": 0.55},
        "esquerda": {"alvo": Vector3(0.15, 0.70, 0.15),
            "dedos": Vector3(-0.2, 0.55, 0.8),
            "dorso": Vector3(0.7, 0.2, -0.6),
            "polo": Vector3(0.85, -0.9, -0.25),
            "fechar": 0.55},
    },
    # comer sentado na cadeira dele: tampo 0,79 e boca
    # ~0,86 na escala dele; ciclo um pouco mais lento que
    # o da mae (crianca mastiga sem pressa)
    &"comer_talher": {
        "direita": {"alvo": Vector3(-0.10, 0.72, 0.30),
            "boca": Vector3(-0.07, 0.86, 0.15), "ciclo": 2.9,
            "dedos": Vector3(0.15, 0.45, 1.0),
            "dorso": Vector3(-0.25, -1.0, 0.10),
            "polo": Vector3(-0.55, -1.0, -0.45), "fechar": 0.8},
        "esquerda": {"alvo": Vector3(0.17, 0.70, 0.27),
            "dedos": Vector3(-0.15, 0.05, 1.0),
            "dorso": Vector3(0.15, -1.0, 0.0),
            "polo": Vector3(0.65, -1.0, -0.45), "fechar": 0.25},
    },
}

## Elevacao do corpo no alcancar_alto (recaptura 2026-12-27:
## a mao parava no topo da cabeca, cotovelo dobrado, nao lia
## prateleira alta). Fator 0..1 segue o envelope do one-shot
## (ou a pose segurada, filho pedindo brinquedo) com blend
## suave, sem pulo: ponta do pe (quadril sobe poucos cm +
## pe em flexao plantar, dedo compensa p/ nao flutuar),
## coluna esticando (translacao distribuida) e inclinando
## p/ longe do braco que alcanca (ombro direito sobe, cabeca
## sai do caminho), leve extensao, pescoco olhando p/ cima e
## clavicula direita elevando (shrug de alcance). Mae ganha
## ~0,16 m de ombro; filho, versao leve ~0,11 m. Angulos em
## rad no espaco do modelo (frente +Z, direita x negativo):
## lateral/extensao/clavicula sao magnitudes, o sinal e
## aplicado em _aplicar_corpo.
## Depois2: a bota nao tem dedo visivel, entao quadril
## subindo 5,5 cm com flexao plantar escondida lia
## levitacao. Ponta do pe contida (mae +2 cm, filho
## +1,5 cm) com a bota inclinada legivel (pe ~0,52 rad) e
## o dedo compensando menos; a altura que a mao perde no
## quadril volta no esticar da coluna, na inclinacao
## lateral e na clavicula -- mao segue acima da cabeca
## (check mede mao x topo e tornozelo x piso).
const CORPO_MAE := {
    "ponta_pe": 0.02, "pe": 0.52, "dedo_pe": -0.18,
    "lateral": [0.075, 0.095, 0.11],
    "extensao": [0.0, 0.02, 0.03],
    "esticar": [0.0, 0.030, 0.032, 0.008],
    "pescoco_lateral": 0.12, "pescoco_extensao": 0.05,
    "clavicula_direita": -1.0, "clavicula_esquerda": -0.08,
}
# v6: cabeca mais alta (+5,5 cm de HeadTop) e braco mais
# curto (-3,3 cm) que o modelo anterior -- com os valores
# antigos a mao parava a 1,116 e o dedo no topo da cabeca.
# Esticar/lateral/clavicula sobem o ombro e o pescoco sai
# do caminho, sem subir o quadril (pe segue no chao).
const CORPO_FILHO := {
    "ponta_pe": 0.015, "pe": 0.50, "dedo_pe": -0.16,
    "lateral": [0.07, 0.09, 0.105],
    "extensao": [0.0, 0.015, 0.02],
    "esticar": [0.0, 0.032, 0.035, 0.009],
    "pescoco_lateral": 0.16, "pescoco_extensao": 0.04,
    "clavicula_direita": -0.95, "clavicula_esquerda": -0.06,
}

## Corpo do colo (depois2: filho ereto de pernas retas
## penduradas lia flutuando). Filho: quadril flexiona e
## abre, joelho dobra, pe aponta -- coxas abracando a
## cintura dela, canelas descendo ao lado dos quadris
## dela; pelvis reclina e o tronco encosta nela. Mae:
## coluna estende leve p/ tras sob o peso, quadril recua
## 1 cm de contrapeso, olhar desce p/ ele. Angulos rad no
## modelo (frente +Z): flexao de quadril/joelho e
## magnitudes, sinais em _ops_colo.
const COLO_FILHO := {
    "pelvis": -0.15, "tronco": 0.10, "pescoco": -0.08,
    # v6: quadril/pernas mais estreitos e idle assimetrico
    # (joelho esq ja nasce aberto x+0,093, dir fechado
    # x-0,036): abducao por lado [dir, esq] compensa p/
    # joelhos simetricos abracando a cintura dela
    "quadril_flexao": 1.08, "quadril_abducao": [0.36, 0.24],
    "joelho": 1.25, "pe": 0.35, "dedo_pe": 0.15,
}
const COLO_MAE := {
    "extensao": [0.025, 0.03, 0.03], "quadril_recuo": 0.01,
    "pescoco": 0.04,
}
const VELOCIDADE_CORPO := 6.0  # /s: acompanha o envelope

var _modelo: Node3D
var _esqueleto: Skeleton3D
var _personagem := ""
var _ossos_corpo := {}  # nome curto -> indice no esqueleto
var _corpo_fator := 0.0
var _corpo_ultimo := 0.0  # fator da ultima aplicacao
var _colo_fator := 0.0    # corpo do colo (pernas/tronco)
var _colo_ultimo := 0.0
# idx -> {base_q, base_pos, ultimo_q, ultimo_pos}: a base e
# a pose que a AnimationTree escreveu; se o osso ainda esta
# exatamente como deixamos (arvore congelada/manual, aplicar
# repetido), a base nao muda e nada acumula
var _base_corpo := {}
var _poses: Dictionary = {}
var _ossos := {}       # lado -> {braco, antebraco, mao, dedos}
var _pose := &""       # pose segurada ("" = bracos livres)
var _pose_externa := &""  # pose de outro modulo (comer/varrer)
var _externa_restante := 0.0  # s ate expirar sem renovar
var _suprimido := false
var _velocidade := 0.0  # corpo andando: balanco do segurar
var _tempo := 0.0
var _congelado := false
var _alcancar_t := -1.0
var _alcancar_dur := 1.15
var _gesto_nome := &""  # one-shot sem corpo (K43 teclar_pc)
var _gesto_t := -1.0
var _gesto_dur := 0.95
var _pesos := {"direita": 0.0, "esquerda": 0.0}
var _alvos := {}       # lado -> spec suavizado atual


## Liga no personagem: o modificador precisa ser filho do
## Skeleton3D (quem cria e o dono); modelo e o no do GLB
## (espaco dos alvos), personagem "mae" ou "filho".
func setup(modelo: Node3D, personagem: String) -> void:
    _modelo = modelo
    _personagem = personagem
    _poses = POSES_MAE if personagem == "mae" else POSES_FILHO
    process_priority = 100  # depois da AnimationTree (0)
    _esqueleto = get_parent() as Skeleton3D
    var esq := _esqueleto
    if esq == null:
        return
    for nome in ["Hips", "Spine", "Spine1", "Spine2", "Neck",
            "HeadTop_End", "RightShoulder", "LeftShoulder",
            "RightUpLeg", "RightLeg", "LeftUpLeg", "LeftLeg",
            "RightFoot", "RightToeBase", "LeftFoot",
            "LeftToeBase", "RightHandIndex4"]:
        _ossos_corpo[nome] = esq.find_bone("mixamorig_" + nome)
    for lado in ["direita", "esquerda"]:
        var prefixo := "mixamorig_Right" if lado == "direita" \
            else "mixamorig_Left"
        var dedos: Array = []
        for dedo in ["HandThumb", "HandIndex"]:
            for junta in [1, 2, 3]:
                var idx := esq.find_bone(
                    prefixo + dedo + str(junta))
                if idx >= 0:
                    dedos.append([idx,
                        0.55 if dedo == "HandThumb" else 1.0])
        _ossos[lado] = {
            "braco": esq.find_bone(prefixo + "Arm"),
            "antebraco": esq.find_bone(prefixo + "ForeArm"),
            "mao": esq.find_bone(prefixo + "Hand"),
            "dedos": dedos,
        }


## Pose segurada ate trocar/limpar ("" limpa). Retorna false
## se o nome nao existe p/ este personagem.
func definir_pose(nome: StringName) -> bool:
    if nome != &"" and not _poses.has(nome):
        return false
    _pose = nome
    return true


## Pose imposta por outro modulo (props_mao: comer_talher na
## refeicao, varrer com a vassoura) sem editar player/filho,
## que chamam definir_pose(contexto) todo frame: a externa
## vence enquanto for renovada (chamar de novo a cada frame
## com ~0,5 s); parar de renovar expira e volta pro contexto
## com a mistura suave de sempre. Suprimido continua mandando.
func definir_pose_externa(nome: StringName,
        duracao := 0.5) -> bool:
    if not _poses.has(nome):
        return false
    _pose_externa = nome
    _externa_restante = maxf(duracao, 0.05)
    return true


func cancelar_pose_externa() -> void:
    _externa_restante = 0.0


func pose_externa() -> StringName:
    return _pose_externa if _externa_restante > 0.0 else &""


## Alcancar one-shot por cima da pose segurada: sobe em
## ~30% do tempo, segura no alto, desce no resto.
func tocar_alcancar(duracao := 1.15) -> void:
    cancelar_gesto()
    _alcancar_dur = maxf(0.4, duracao)
    _alcancar_t = 0.0


func cancelar_alcancar() -> void:
    _alcancar_t = -1.0


func alcancando() -> bool:
    return _alcancar_t >= 0.0


## Gesto one-shot de uma pose qualquer (K43: teclar_pc ao
## ligar o PC sentada): mesmo envelope sobe-segura-desce do
## alcancar, misturado sobre a pose segurada, mas sem a
## camada de corpo (nada de ponta do pe sentada). Um gesto
## por vez: tocar outro (ou o alcancar) substitui.
func tocar_gesto(nome: StringName, duracao := 0.95) -> bool:
    if not _poses.has(nome):
        return false
    _alcancar_t = -1.0
    _gesto_nome = nome
    _gesto_dur = maxf(0.4, duracao)
    _gesto_t = 0.0
    return true


func cancelar_gesto() -> void:
    _gesto_t = -1.0
    _gesto_nome = &""


func gestando() -> bool:
    return _gesto_t >= 0.0


## Acao de corpo inteiro assumiu os bracos (preparar bebida,
## telefone, gesto, deitar): camada sai suave e volta quando
## a acao acabar, se a pose segurada continuar valendo.
func definir_suprimido(valor: bool) -> void:
    _suprimido = valor


func definir_velocidade(valor: float) -> void:
    _velocidade = valor


func pose_atual() -> StringName:
    if alcancando():
        return &"alcancar_alto"
    if gestando():
        return _gesto_nome
    return pose_externa() if pose_externa() != &"" else _pose


func peso_atual() -> float:
    return maxf(float(_pesos["direita"]),
        float(_pesos["esquerda"]))


## Screenshot/teste: pose cheia e parada (sem respiracao/
## balanco) ate soltar_congelamento().
func congelar_pose(nome: StringName) -> bool:
    if not definir_pose(nome):
        return false
    _congelado = true
    # corpo acompanha a foto: alcancar congelado = elevacao
    # cheia, colo congelado = pernas/tronco do colo; outra
    # pose congelada = corpo de volta ao normal
    _corpo_fator = 1.0 if nome == &"alcancar_alto" else 0.0
    _colo_fator = 1.0 if nome in [&"colo", &"segurar_colo"] \
        else 0.0
    if nome == &"alcancar_alto":
        _alcancar_t = _alcancar_dur * 0.5  # topo do envelope
    var spec_pose: Dictionary = _poses.get(nome, {})
    for lado in _pesos:
        _pesos[lado] = 1.0 if spec_pose.has(lado) else 0.0
        if spec_pose.has(lado):
            _alvos[lado] = (spec_pose[lado] as Dictionary) \
                .duplicate()
    return true


func soltar_congelamento() -> void:
    _congelado = false
    _alcancar_t = -1.0
    cancelar_gesto()


## Posicao da mao no espaco do modelo (teste mede altura/
## frente sem screenshot). lado: "direita"/"esquerda".
func mao_posicao_modelo(lado: String) -> Vector3:
    var esq := _esqueleto
    if esq == null or _modelo == null \
            or not _ossos.has(lado):
        return Vector3.ZERO
    var mundo: Vector3 = esq.global_transform \
        * esq.get_bone_global_pose(
            int(_ossos[lado]["mao"])).origin
    return _modelo.global_transform.affine_inverse() * mundo


## Posicao de um osso do corpo no espaco do modelo (teste
## mede dedo x topo da cabeca sem screenshot).
func osso_posicao_modelo(nome: String) -> Vector3:
    var esq := _esqueleto
    var idx := int(_ossos_corpo.get(nome, -1))
    if esq == null or _modelo == null or idx < 0:
        return Vector3.ZERO
    var mundo: Vector3 = esq.global_transform \
        * esq.get_bone_global_pose(idx).origin
    return _modelo.global_transform.affine_inverse() * mundo


func estado() -> Dictionary:
    return {"pose": pose_atual(), "externa": pose_externa(),
        "peso": peso_atual(),
        "corpo": _corpo_fator, "colo": _colo_fator,
        "mao_direita": mao_posicao_modelo("direita"),
        "mao_esquerda": mao_posicao_modelo("esquerda"),
        "dedo_direito": osso_posicao_modelo("RightHandIndex4"),
        "cabeca_topo": osso_posicao_modelo("HeadTop_End"),
        "quadril": osso_posicao_modelo("Hips"),
        "joelho_direito": osso_posicao_modelo("RightLeg"),
        "joelho_esquerdo": osso_posicao_modelo("LeftLeg"),
        "pe_direito": osso_posicao_modelo("RightFoot"),
        "pe_esquerdo": osso_posicao_modelo("LeftFoot")}


func _envelope_alcancar() -> float:
    return _envelope(_alcancar_t, _alcancar_dur)


func _envelope_gesto() -> float:
    return _envelope(_gesto_t, _gesto_dur)


## Sobe em 30%, segura no meio, desce nos ultimos 30%.
func _envelope(t: float, duracao: float) -> float:
    if t < 0.0:
        return 0.0
    var f := clampf(t / duracao, 0.0, 1.0)
    if f < 0.30:
        return smoothstep(0.0, 0.30, f)
    if f > 0.70:
        return 1.0 - smoothstep(0.70, 1.0, f)
    return 1.0


func _process(delta: float) -> void:
    aplicar(delta)


## Aplica a camada sobre a pose que a AnimationTree acabou
## de escrever. Publico p/ teste/screenshot forcarem um passo
## sem esperar quadro (a suite chama _process na mao em
## varios lugares; aqui o relogio anda pelo delta passado).
func aplicar(delta: float) -> void:
    var esq := _esqueleto
    if esq == null or _modelo == null or _ossos.is_empty():
        return
    if _pose == &"" and _externa_restante <= 0.0 \
            and _alcancar_t < 0.0 and _gesto_t < 0.0 \
            and peso_atual() < 0.002 \
            and _corpo_fator < 0.002 and _corpo_ultimo < 0.002 \
            and _colo_fator < 0.002 and _colo_ultimo < 0.002:
        return  # bracos livres: custo zero no menu/idle
    if not _congelado:
        _tempo += delta
        if _externa_restante > 0.0:
            _externa_restante -= delta
        if _alcancar_t >= 0.0:
            _alcancar_t += delta
            if _alcancar_t >= _alcancar_dur:
                _alcancar_t = -1.0
        if _gesto_t >= 0.0:
            _gesto_t += delta
            if _gesto_t >= _gesto_dur:
                cancelar_gesto()
    # pose que vale neste quadro: externa renovada vence o
    # contexto; corpo/colo seguem ela igual (comer/varrer nao
    # tem camada de corpo, entao recolhem se estavam ativos)
    var pose_valendo := pose_externa() \
        if pose_externa() != &"" else _pose
    var envelope := _envelope_alcancar()
    # corpo: segue o envelope do one-shot ou a pose segurada
    # de alcancar (filho pedindo brinquedo); suprimido desce
    if not _congelado:
        var corpo_alvo := envelope
        if pose_valendo == &"alcancar_alto":
            corpo_alvo = maxf(corpo_alvo, 1.0)
        if _suprimido:
            corpo_alvo = 0.0
        _corpo_fator = move_toward(_corpo_fator, corpo_alvo,
            VELOCIDADE_CORPO * delta)
        if corpo_alvo == 0.0 and _corpo_fator < 0.02:
            _corpo_fator = 0.0  # restaura a base exata
        # corpo do colo segue a pose segurada; alcancar por
        # cima (ou suprimido) recolhe -- nunca os dois cheios
        var colo_alvo := 1.0 if pose_valendo in [&"colo",
            &"segurar_colo"] else 0.0
        if _suprimido or envelope > 0.0:
            colo_alvo = 0.0
        _colo_fator = move_toward(_colo_fator, colo_alvo,
            VELOCIDADE_CORPO * delta)
        if colo_alvo == 0.0 and _colo_fator < 0.02:
            _colo_fator = 0.0
    if _corpo_fator > 0.0001 or _corpo_ultimo > 0.0001 \
            or _colo_fator > 0.0001 or _colo_ultimo > 0.0001:
        var f := _corpo_fator
        var c := _colo_fator
        _aplicar_corpo(esq, f * f * (3.0 - 2.0 * f),
            c * c * (3.0 - 2.0 * c))
        _corpo_ultimo = _corpo_fator
        _colo_ultimo = _colo_fator
    var segurada: Dictionary = _poses.get(pose_valendo, {})
    var alcancar: Dictionary = _poses.get(&"alcancar_alto", {})
    var gesto: Dictionary = _poses.get(_gesto_nome, {}) \
        if gestando() else {}
    var envelope_gesto := _envelope_gesto()
    for lado in ["direita", "esquerda"]:
        var spec_seg: Dictionary = segurada.get(lado, {})
        var spec_alc: Dictionary = alcancar.get(lado, {})
        var spec_gesto: Dictionary = gesto.get(lado, {})
        var peso_alvo := 0.0
        var spec: Dictionary = {}
        if envelope > 0.0 and not spec_alc.is_empty():
            spec = spec_alc if spec_seg.is_empty() \
                else _misturar_spec(spec_seg, spec_alc, envelope)
            peso_alvo = envelope
        elif envelope_gesto > 0.0 and not spec_gesto.is_empty():
            # K43: gesto sobre a pose segurada (ou do colo
            # livre); com pose segurada o peso ja esta cheio
            # e so o alvo mistura, sem pop
            spec = spec_gesto if spec_seg.is_empty() \
                else _misturar_spec(spec_seg, spec_gesto,
                    envelope_gesto)
            peso_alvo = envelope_gesto \
                if spec_seg.is_empty() else 1.0
        elif not spec_seg.is_empty():
            spec = spec_seg
            # alcancar/gesto com a outra mao: recolhe suave
            peso_alvo = 1.0 - maxf(envelope, envelope_gesto)
        if _suprimido:
            peso_alvo = 0.0
        if _congelado:
            peso_alvo = float(_pesos[lado])
        else:
            _pesos[lado] = move_toward(float(_pesos[lado]),
                peso_alvo, VELOCIDADE_PESO * delta)
        var peso := float(_pesos[lado])
        if peso < 0.002 or spec.is_empty():
            continue
        if not _alvos.has(lado) or peso < 0.05:
            _alvos[lado] = spec.duplicate()
        elif not _congelado:
            _alvos[lado] = _misturar_spec(
                _alvos[lado], spec,
                clampf(VELOCIDADE_ALVO * delta, 0.0, 1.0))
        _aplicar_braco(esq, lado, _alvos[lado],
            peso * peso * (3.0 - 2.0 * peso))


## Elevacao procedural do corpo (ver CORPO_MAE/CORPO_FILHO),
## aplicada ANTES do IK dos bracos: o ombro ja sobe e o alvo
## alto fica alcancavel com o braco estendido. Cada osso
## parte da pose que a AnimationTree escreveu (base); com a
## arvore congelada e aplicar repetido, a base e preservada
## (osso identico ao que deixamos) e nada acumula.
func _somar_op(ops: Array, nome: String, q: Quaternion,
        desloc := Vector3.ZERO) -> void:
    for op in ops:
        if op[0] == nome:
            op[1] = q * (op[1] as Quaternion)
            op[2] = (op[2] as Vector3) + desloc
            return
    ops.append([nome, q, desloc])


func _profundidade(esq: Skeleton3D, nome: String) -> int:
    var idx := int(_ossos_corpo.get(nome, -1))
    var d := 0
    while idx >= 0:
        idx = esq.get_bone_parent(idx)
        d += 1
    return d


## Ops do corpo do colo (ver COLO_FILHO/COLO_MAE). Sinais no
## modelo (frente +Z, direita x negativo): flexao de
## quadril gira a coxa p/ frente (eixo X negativo), joelho
## dobra p/ tras (X positivo), abducao abre p/ fora (eixo
## Z, sinal por lado).
func _ops_colo(ops: Array, c: float) -> void:
    if _personagem == "mae":
        var m: Dictionary = COLO_MAE
        var extensao: Array = m["extensao"]
        _somar_op(ops, "Hips", Quaternion.IDENTITY,
            Vector3(0.0, 0.0,
                -float(m["quadril_recuo"]) * c))
        var coluna := ["Spine", "Spine1", "Spine2"]
        for i in 3:
            _somar_op(ops, coluna[i],
                Quaternion(Vector3.RIGHT,
                    -float(extensao[i]) * c))
        _somar_op(ops, "Neck", Quaternion(Vector3.RIGHT,
            float(m["pescoco"]) * c))
        return
    var p: Dictionary = COLO_FILHO
    _somar_op(ops, "Hips", Quaternion(Vector3.RIGHT,
        float(p["pelvis"]) * c))
    _somar_op(ops, "Spine2", Quaternion(Vector3.RIGHT,
        float(p["tronco"]) * c))
    _somar_op(ops, "Neck", Quaternion(Vector3.RIGHT,
        float(p["pescoco"]) * c))
    var abducao: Array = p["quadril_abducao"]
    for i_lado in 2:
        var lado: String = ["Right", "Left"][i_lado]
        var sinal := -1.0 if lado == "Right" else 1.0
        # abducao ANTES da flexao: com a coxa ja p/ frente,
        # girar no eixo Z quase nao abre o joelho (v6 parava
        # a |x| 0,09); abduzindo a coxa p/ baixo e flexionando
        # depois, o joelho abre de verdade abracando ela
        _somar_op(ops, lado + "UpLeg",
            Quaternion(Vector3.RIGHT,
                -float(p["quadril_flexao"]) * c)
            * Quaternion(Vector3.BACK,
                sinal * float(abducao[i_lado]) * c))
        _somar_op(ops, lado + "Leg",
            Quaternion(Vector3.RIGHT,
                float(p["joelho"]) * c))
        _somar_op(ops, lado + "Foot",
            Quaternion(Vector3.RIGHT,
                float(p["pe"]) * c))
        _somar_op(ops, lado + "ToeBase",
            Quaternion(Vector3.RIGHT,
                float(p["dedo_pe"]) * c))


func _aplicar_corpo(esq: Skeleton3D, f: float,
        c: float) -> void:
    # ops [osso, rotacao no modelo, deslocamento] somando
    # alcance (f) e colo (c) numa passada so: aplicar os
    # dois em sequencia recapturaria a base ja modificada e
    # acumularia com a arvore congelada. Ordem pai -> filho:
    # a base global do pai ja inclui o efeito dele quando o
    # filho e calculado.
    var ops: Array = []
    if f > 0.0 or _corpo_ultimo > 0.0:
        var p: Dictionary = CORPO_MAE \
            if _personagem == "mae" else CORPO_FILHO
        var lateral: Array = p["lateral"]
        var extensao: Array = p["extensao"]
        var esticar: Array = p["esticar"]
        _somar_op(ops, "Hips", Quaternion.IDENTITY,
            Vector3(0.0, float(p["ponta_pe"]) * f, 0.0))
        var coluna := ["Spine", "Spine1", "Spine2"]
        for i in 3:
            # lateral (eixo Z) + extensao (eixo X, negativo
            # = arquear p/ tras, olhar p/ cima)
            _somar_op(ops, coluna[i],
                Quaternion(Vector3.RIGHT,
                    -float(extensao[i]) * f)
                * Quaternion(Vector3.BACK,
                    -float(lateral[i]) * f),
                Vector3(0.0, float(esticar[i]) * f, 0.0))
        _somar_op(ops, "Neck",
            Quaternion(Vector3.RIGHT,
                -float(p["pescoco_extensao"]) * f)
            * Quaternion(Vector3.BACK,
                -float(p["pescoco_lateral"]) * f),
            Vector3(0.0, float(esticar[3]) * f, 0.0))
        _somar_op(ops, "RightShoulder",
            Quaternion(Vector3.BACK,
                float(p["clavicula_direita"]) * f))
        _somar_op(ops, "LeftShoulder",
            Quaternion(Vector3.BACK,
                float(p["clavicula_esquerda"]) * f))
        for lado in ["Right", "Left"]:
            _somar_op(ops, lado + "Foot",
                Quaternion(Vector3.RIGHT,
                    float(p["pe"]) * f))
            _somar_op(ops, lado + "ToeBase",
                Quaternion(Vector3.RIGHT,
                    float(p["dedo_pe"]) * f))
    if c > 0.0 or _colo_ultimo > 0.0:
        _ops_colo(ops, c)
    # pai antes do filho sempre (alcance poe o pe, colo poe
    # quadril/joelho: sem ordenar, o pe leria o pai velho)
    ops.sort_custom(func(a: Array, b: Array) -> bool:
        return _profundidade(esq, a[0]) \
            < _profundidade(esq, b[0]))
    # rotacao do espaco do modelo -> espaco do esqueleto
    var conv := (esq.global_transform.basis.inverse()
        * _modelo.global_transform.basis).orthonormalized()
    for op in ops:
        var nome: String = op[0]
        var idx := int(_ossos_corpo.get(nome, -1))
        if idx < 0:
            continue
        var atual_q := esq.get_bone_pose_rotation(idx)
        var atual_pos := esq.get_bone_pose_position(idx)
        # base de rotacao e posicao INDEPENDENTES: o idle pode
        # ter track de rotacao da coluna mas nao de posicao --
        # a arvore reescreve uma e nao a outra, e capturar as
        # duas juntas fazia o esticar acumular a cada quadro
        var guardado: Dictionary = _base_corpo.get(idx, {})
        var base_q := atual_q
        var base_pos := atual_pos
        if not guardado.is_empty():
            if atual_q.dot(guardado["ultimo_q"]) > 0.999999:
                base_q = guardado["base_q"]
            if atual_pos.distance_to(
                    guardado["ultimo_pos"]) < 0.00001:
                base_pos = guardado["base_pos"]
        var q_modelo: Quaternion = op[1]
        var pai := esq.get_bone_parent(idx)
        var base_pai := Basis.IDENTITY
        if pai >= 0:
            base_pai = esq.get_bone_global_pose(pai).basis
        var novo_q := base_q
        if q_modelo != Quaternion.IDENTITY:
            var q_esq := Quaternion(conv * Basis(q_modelo)
                * conv.inverse())
            var pai_orto := base_pai.orthonormalized()
            novo_q = Quaternion(pai_orto.inverse()
                * Basis(q_esq) * pai_orto) * base_q
        var novo_pos := base_pos
        var desloc: Vector3 = op[2]
        if desloc != Vector3.ZERO:
            var desloc_esq: Vector3 = \
                esq.global_transform.basis.inverse() \
                * (_modelo.global_transform.basis * desloc)
            novo_pos = base_pos \
                + base_pai.inverse() * desloc_esq
        esq.set_bone_pose_rotation(idx, novo_q)
        esq.set_bone_pose_position(idx, novo_pos)
        _base_corpo[idx] = {"base_q": base_q,
            "base_pos": base_pos, "ultimo_q": novo_q,
            "ultimo_pos": novo_pos}
    if esq.has_method("force_update_all_bone_transforms"):
        esq.call("force_update_all_bone_transforms")


func _misturar_spec(a: Dictionary, b: Dictionary,
        f: float) -> Dictionary:
    # boca/ciclo/balanco (comer/varrer): sem o campo dos dois
    # lados, vale o de quem tem (boca nasce no alvo p/ nao
    # saltar ao entrar na pose de comer)
    var boca_a: Vector3 = a.get("boca", a["alvo"])
    var boca_b: Vector3 = b.get("boca", b["alvo"])
    return {
        "alvo": (a["alvo"] as Vector3).lerp(b["alvo"], f),
        "boca": boca_a.lerp(boca_b, f),
        "ciclo": lerpf(float(a.get("ciclo", 0.0)),
            float(b.get("ciclo", 0.0)), f),
        "balanco": lerpf(float(a.get("balanco", 0.0)),
            float(b.get("balanco", 0.0)), f),
        "dedos": (a["dedos"] as Vector3).lerp(
            b["dedos"], f).normalized(),
        "dorso": (a["dorso"] as Vector3).lerp(
            b["dorso"], f).normalized(),
        "polo": (a["polo"] as Vector3).lerp(
            b["polo"], f).normalized(),
        "fechar": lerpf(float(a["fechar"]),
            float(b["fechar"]), f),
        "pulo": lerpf(float(a.get("pulo", 0.0)),
            float(b.get("pulo", 0.0)), f),
    }


## Direcao do espaco do modelo -> espaco do esqueleto.
func _direcao_esqueleto(esq: Skeleton3D,
        dir_modelo: Vector3) -> Vector3:
    var mundo: Vector3 = _modelo.global_transform.basis \
        * dir_modelo
    return (esq.global_transform.basis.inverse() * mundo) \
        .normalized()


func _aplicar_braco(esq: Skeleton3D, lado: String,
        spec: Dictionary, peso: float) -> void:
    var ossos: Dictionary = _ossos[lado]
    var i_braco := int(ossos["braco"])
    var i_ante := int(ossos["antebraco"])
    var i_mao := int(ossos["mao"])
    if i_braco < 0 or i_ante < 0 or i_mao < 0:
        return
    var pose_braco := esq.get_bone_global_pose(i_braco)
    var pose_ante := esq.get_bone_global_pose(i_ante)
    var pose_mao := esq.get_bone_global_pose(i_mao)
    var ombro := pose_braco.origin
    var l1 := ombro.distance_to(pose_ante.origin)
    var l2 := pose_ante.origin.distance_to(pose_mao.origin)
    if l1 < 0.001 or l2 < 0.001:
        return
    # alvo com vida: respiracao leve, balanco andando e o
    # pulinho do pedir_colo (congelado = alvo exato da tabela)
    var alvo_local: Vector3 = spec["alvo"]
    if not _congelado:
        # comer_talher: ciclo prato -> boca com pausa nos
        # dois (espeta/mastiga), nao pendulo continuo
        var ciclo := float(spec.get("ciclo", 0.0))
        if ciclo > 0.1 and spec.has("boca"):
            var fase := fmod(_tempo, ciclo) / ciclo
            var f_boca := 0.0
            if fase < 0.32:
                f_boca = 0.0
                # espetadinha no prato antes de subir
                alvo_local.y -= sin(fase / 0.32 * PI) * 0.012
            elif fase < 0.52:
                f_boca = smoothstep(0.32, 0.52, fase)
            elif fase < 0.68:
                f_boca = 1.0
            elif fase < 0.88:
                f_boca = 1.0 - smoothstep(0.68, 0.88, fase)
            alvo_local = alvo_local.lerp(
                spec["boca"], f_boca)
        # varrer: balanco lateral das duas maos na mesma fase
        var balanco := float(spec.get("balanco", 0.0))
        if balanco > 0.001:
            alvo_local.x += sin(_tempo * 3.4) * balanco
            alvo_local.z += cos(_tempo * 3.4) \
                * balanco * 0.45
        alvo_local.y += sin(_tempo * 2.2) * 0.004 \
            + sin(_tempo * 7.0) * float(spec.get("pulo", 0.0)) \
            + sin(_tempo * 9.3) * 0.006 \
                * clampf(_velocidade / 1.2, 0.0, 1.0)
    var alvo: Vector3 = esq.global_transform.affine_inverse() \
        * (_modelo.global_transform * alvo_local)
    var para_alvo := alvo - ombro
    var dist := clampf(para_alvo.length(),
        absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
    var eixo := para_alvo.normalized()
    var pulso := ombro + eixo * dist
    # cotovelo pela lei dos cossenos, pro lado do polo
    var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
    var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
    var polo := _direcao_esqueleto(esq, spec["polo"])
    var perp := polo - eixo * polo.dot(eixo)
    if perp.length() < 0.05:
        perp = (pose_ante.origin - ombro) \
            - eixo * (pose_ante.origin - ombro).dot(eixo)
    var cotovelo := ombro + eixo * a + perp.normalized() * h
    # braco: gira o eixo Y do osso (ombro->cotovelo) p/ o alvo
    var base_braco := pose_braco.basis.orthonormalized()
    var base_pai := esq.get_bone_global_pose(
        esq.get_bone_parent(i_braco)).basis.orthonormalized()
    var base_braco_alvo := Basis(Quaternion(
        base_braco.y.normalized(),
        (cotovelo - ombro).normalized())) * base_braco
    var q_braco := _misturar_quat(
        esq.get_bone_pose_rotation(i_braco),
        Quaternion(base_pai.inverse() * base_braco_alvo), peso)
    esq.set_bone_pose_rotation(i_braco, q_braco)
    var base_braco_final := base_pai * Basis(q_braco)
    var cotovelo_final := ombro \
        + base_braco_final.y.normalized() * l1
    # antebraco: idem, cotovelo->pulso, ja com o braco girado
    var base_ante := pose_ante.basis.orthonormalized()
    var base_ante_atual := (base_braco_final
        * base_braco.inverse()) * base_ante
    var base_ante_alvo := Basis(Quaternion(
        base_ante_atual.y.normalized(),
        (pulso - cotovelo_final).normalized())) \
        * base_ante_atual
    var q_ante := _misturar_quat(
        esq.get_bone_pose_rotation(i_ante),
        Quaternion(base_braco_final.inverse()
            * base_ante_alvo), peso)
    esq.set_bone_pose_rotation(i_ante, q_ante)
    var base_ante_final := base_braco_final * Basis(q_ante)
    # mao: dedos e dorso da tabela (palma p/ cima segurando,
    # dedos p/ cima alcancando); X fecha a base destrorsa
    var dedos := _direcao_esqueleto(esq, spec["dedos"])
    var dorso := _direcao_esqueleto(esq, spec["dorso"])
    var eixo_x := dedos.cross(dorso).normalized()
    var eixo_z := eixo_x.cross(dedos).normalized()
    var base_mao_alvo := Basis(eixo_x, dedos, eixo_z)
    var q_mao := _misturar_quat(
        esq.get_bone_pose_rotation(i_mao),
        Quaternion(base_ante_final.inverse()
            * base_mao_alvo), peso)
    esq.set_bone_pose_rotation(i_mao, q_mao)
    # dedos fecham em volta do objeto (polegar menos); a
    # partir do repouso, nao da pose animada: aplicar 2x no
    # mesmo quadro (teste forcando passo) nao dobra em dobro
    var fechar := float(spec["fechar"])
    if fechar > 0.01:
        for dedo in ossos["dedos"]:
            var idx := int(dedo[0])
            var atual := esq.get_bone_pose_rotation(idx)
            var dobrado := Quaternion(
                esq.get_bone_rest(idx).basis.orthonormalized()) \
                * Quaternion(Vector3.RIGHT,
                    -fechar * float(dedo[1]))
            esq.set_bone_pose_rotation(idx,
                _misturar_quat(atual, dobrado, peso))


func _misturar_quat(a: Quaternion, b: Quaternion,
        peso: float) -> Quaternion:
    if a.dot(b) < 0.0:
        b = -b
    return a.slerp(b, peso).normalized()
