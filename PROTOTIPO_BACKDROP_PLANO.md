# Protótipo plano+relevo (P1.2) — inventário técnico + UMA vista

> Frente de código, 2026-12-27. Pedido do Lukas: substituir o que
> puder por imagem plana + textura com relevo (normal/bump),
> principalmente condomínio, mercadinho, carros e produtos, sem
> deixar feio; A/B aprovado por ele antes de espalhar.
> **Este protótipo não espalha nada e não apaga o atual.**

## Como alternar o A/B (fachada do Mercadão)

1. Jogar normal até a frente do mercado (táxi).
2. **F9** alterna fachada atual (GLB) ⇄ fachada plana+relevo,
   na mesma sessão, sem sair do lugar.
3. Ou lançar com `--backdrop-plano` para já nascer no plano.
4. Padrão sem flag = **desligado**, jogo idêntico ao de hoje
   (textura do plano só carrega no primeiro ligar).

Colisão, alvo da porta, teleporte e NPCs não mudam nos dois
lados: já eram caixas/lógica em código.

## Inventário medido (antes)

Tris/primitivas lidos dos GLB; exterior em código medido pelo
próprio jogo (`EXTERIOR_I`, headless, 2026-12-27).

| Frente | Arquivo(s) | Tris | Draws/primitivas | Leitura |
|---|---|---:|---:|---|
| Condomínio + diorama + rua + área comum + portaria (código mesclado por direção/material) | `exterior_vivo.gd` | 10.149 | 38 total / 31 pior moldura c/ sombra, 7 materiais, 386 janelas MultiMesh | já é o sistema leve; prédios distantes são caixas mescladas — virar plano economiza tris, mas os grupos mesclados por direção **não permitem esconder só o fundo** sem refatorar a fusão |
| Exterior antigo (escondido em runtime) | `assets/exterior.glb` (286 KB) | 9.036 | 14 | peso morto de disco/carga: continua no `main.tscn`, invisível. Candidato a sair depois do A/B (não apagado aqui) |
| Carros da rua (2, em código) | `exterior_vivo.gd` | ~194/carro c/ blob | 2/carro | já mesclados/emissivos; plano billboard perderia o loop 3D por ~390 tris |
| Táxi | `assets/mercado/taxi.glb` (95 KB) | 620 | 11 | rodas+calotas = 352 tris (57%); lateral já é textura. Enxugar roda rende mais que achatar o táxi |
| Fachada do mercado | `assets/mercado/mercado-fachada.glb` (108 KB) | 112 | 7 | já quase plana+textura → virou a vista do protótipo |
| Interior do mercado | `assets/mercado/mercado-interior.glb` (432 KB) | 3.468 | 22 | produtos = 2.688 tris (78%) em 2 primitivas texturizadas; prateleiras 288; resto é caixa barata. **Maior alvo real do mercado** |
| Produtos (atlas) | `assets/mercado/produtos.png` 512² | — | — | já é atlas único; produto de fundo já é textura em caixa |
| Texturas do mercado | `assets/mercado/*.png` (29) | — | — | fachada 1024×512, nome/banner 1024, setores/produtos 512, normais 128 — import VRAM+mipmaps conferidos |

## Protótipo entregue (depois, só com F9/flag)

- `backdrop_plano_prototipo.gd` (módulo novo, dono: código):
  4 camadas — fachada pintada com **normal map derivado da
  própria pintura** (`assets/mercado/prototipo-fachada-normal.png`,
  512×256, 48 KB, import VRAM+mipmaps), placa do nome avançada,
  vidro da porta, sólidos mesclados (cornija, faixa, retornos
  laterais, caixilho, calçada) em vertex color.
- **34 tris / 4 draws, sem passe de sombra** contra
  **112 tris / 7 primitivas (+ sombra)** da fachada GLB:
  −70% tris, −43% draws **nesta vista**.
- Integração mínima: 8 linhas em `pedidos_filhas.gd`
  (`_construir_mercado` + preload). Nada mais tocado.

## Limites honestos

- O ganho absoluto é pequeno (78 tris) porque a fachada já era
  plana+textura. O valor do protótipo é provar a receita e o
  A/B reversível; o ganho de verdade está no interior/produtos
  (2.688 tris) e no fundo do condomínio — **só depois do A/B
  aprovado**, um item por vez.
- Normal derivado de pintura é sugestão de borda, não volume
  assado de modelo: pode ler bonito sob o sol ou sujo de perto.
  Quem decide é o olho do Lukas no F9, girando a câmera.
- Plano não projeta sombra (GLB projetava): conferir se a
  frente do mercado perde âncora no chão.
- Números são de geometria/draw, não FPS: FPS só fecha no
  notebook dele (P0.3/F3), como manda a lista.
- Checks: `--teste-fase-j` OK desligado e com
  `--backdrop-plano`; liga/desliga do módulo testado isolado
  (34 tris/4 draws, fachada GLB volta ao desligar).
