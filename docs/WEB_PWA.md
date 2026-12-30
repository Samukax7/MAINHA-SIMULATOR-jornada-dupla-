# MAINHA SIMULATOR no navegador (instalável no Android)

Objetivo: jogar no navegador do celular e instalar na tela inicial
(PWA), sem loja.

## Como funciona
- Preset **Web** em `export_presets.cfg`: Godot 4.8, Compatibility,
  `variant/thread_support=false` (roda em host estático sem headers
  COOP/COEP — o GitHub Pages não permite header customizado) e
  `progressive_web_app/enabled=true` (manifest + service worker:
  instalável e offline depois da primeira visita).
- `.github/workflows/pages.yml` exporta e publica no GitHub Pages a
  cada push na `main` (ou manual, em Actions > Run workflow).
  URL esperada: https://samukax7.github.io/MAINHA-SIMULATOR/
- No Android/Chrome: abrir a URL > menu > "Instalar app" /
  "Adicionar à tela inicial".

## Pré-requisitos (estado em 2026-12-27)
1. Assets binários (`assets/*.glb`, PNG/JPG, áudio) precisam estar no
   repositório — o conector usado pela Muse só sobe texto; ver README.
2. Ativar Pages: Settings > Pages > Source: **GitHub Actions**
   (repositório público: ok).
3. Ícones PWA 144/180/512 ainda vazios no preset — gerar do letreiro
   e apontar nos campos `progressive_web_app/icon_*`.
4. Camada touch/joystick (lista 3, K41) antes de divulgar o link:
   sem ela, no celular não há como andar/interagir direito.

## Avisos
- Primeiro carregamento baixa a engine wasm (dezenas de MB, gzipado
  pelo Pages); depois o service worker cacheia.
- Save no navegador = IndexedDB; limpar dados do site apaga o save.
- Celular fraco: 720p interno, cap 30 FPS e interruptores de
  glow/partícula/espelho já existem no jogo.
