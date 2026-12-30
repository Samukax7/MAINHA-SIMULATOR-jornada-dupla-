# MAINHA SIMULATOR no navegador (instalável no Android)

Objetivo: jogar no navegador do celular e instalar na tela inicial
(PWA), sem loja.

## Rota escolhida: Pages servindo `docs/` (modelo aurorapet)

Sem workflow e sem automação: o export web pronto mora em `docs/` e o
GitHub Pages só serve os arquivos. O `pages.yml` **não é necessário**
nesta rota — ele só faria sentido se quiséssemos o robô do Actions
exportando o fonte a cada push.

- Preset **Web** em `export_presets.cfg`: Godot 4.8, Compatibility,
  `variant/thread_support=false` (roda em host estático sem headers
  COOP/COEP — o GitHub Pages não permite header customizado) e
  `progressive_web_app/enabled=true` (manifest + service worker:
  instalável e offline depois da primeira visita).
- URL esperada: https://samukax7.github.io/MAINHA-SIMULATOR-jornada-dupla-/
- No Android/Chrome: abrir a URL > menu > "Instalar app" /
  "Adicionar à tela inicial".

## O bloqueio atual (tamanho, não permissão)

O export web tem ~102 MB, com `index.pck` de ~74 MB e `index.wasm` de
~32 MB. O upload pelo site do GitHub aceita no máximo **25 MB por
arquivo**, e a integração da Muse só escreve texto. Então o export
entra por uma destas vias, todas na mão do dono do repositório:

1. `git push` de uma cópia local (arquivos grandes pedem Git LFS
   acima de 100 MB; os nossos ficam abaixo disso, mas o repo cresce
   rápido a cada build).
2. Workflow do Actions exportando do fonte — exige o `pages.yml`
   adicionado pelo dono e os assets binários já no repositório.

Enquanto isso, as builds jogáveis vivem nas Releases (APK/Windows/
Linux). Ver [BUILDS_E_RELEASES.md](BUILDS_E_RELEASES.md).

## Avisos

- Primeiro carregamento baixa a engine wasm (dezenas de MB, gzipado
  pelo Pages); depois o service worker cacheia.
- Save no navegador = IndexedDB; limpar dados do site apaga o save.
- Celular fraco: 720p interno, cap 30 FPS e interruptores de
  glow/partícula/espelho já existem no jogo.
