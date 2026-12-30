# Builds, releases e versão web

Como o MAINHA chega a quem joga — e o que cada rota exige.

## As três rotas (e o que o GitHub faz sozinho)

O GitHub **não monta o jogo a partir do fonte sozinho**: ele hospeda
arquivos e, se mandarem, executa automação. São três caminhos:

1. **Pages servindo `docs/` (modelo aurorapet)** — o export web pronto
   é commitado na pasta `docs/` e o Pages só serve os arquivos, sem
   automação nenhuma. É assim que o
   [aurorapet](https://github.com/Samukax7/aurorapet) funciona: export
   em `docs/index.html` + `.pck` + `.wasm`, Pages apontado pra pasta.
   **Não precisa de `pages.yml`.**
2. **Workflow do Actions (`pages.yml`)** — a cada push, um robô do
   GitHub instala a Godot, exporta o fonte e publica. Automático, mas
   exige o arquivo de workflow (que só o dono do repositório pode
   adicionar) e os assets binários dentro do repo.
3. **Releases** — builds prontas (APK, Windows, Linux) anexadas a uma
   versão com notas. Quem joga baixa e roda; quem segue o repo recebe
   o aviso de nova versão.

## O plano adotado

- **Releases** para APK + Windows (+ Linux), atualizadas a cada build
  nova, com notas tiradas do [CHANGELOG](../CHANGELOG.md). É a rota
  principal enquanto o jogo está em desenvolvimento.
- **Pages via `docs/`** para a versão de navegador, quando o export
  web entrar no repositório (ver limites abaixo). Sem workflow.
- `pages.yml` **não é necessário** em nenhuma das duas rotas acima.

## Limites honestos (o que precisa da mão do Lukas)

A integração que a Muse usa só escreve **arquivos de texto**. Binários
não sobem por ela — nem assets, nem builds, nem o export web:

| Item | Tamanho | Como entra |
|---|---|---|
| `assets/` (260 binários: GLB/PNG/JPG/áudio) | ~33 MB | Arrastar as subpastas em *Add file > Upload files* (limite do site: 100 arquivos e 25 MB por arquivo, por envio) ou `git push` local |
| APK Android | ~74 MB | Anexar na Release (arrastar na tela da release; limite 2 GB por arquivo) |
| ZIP Windows/Linux | ~55–62 MB | Anexar na Release, idem |
| Export web (`index.pck` ~74 MB + `index.wasm` ~32 MB) | ~102 MB | **Não cabe no arrastar** (25 MB/arquivo): precisa de `git push` local, Git LFS, ou do workflow do Actions |

Enquanto os assets não entram, o fonte neste repositório abre na
Godot mas a casa nasce vazia — as builds das Releases já vão
completas, então quem só quer jogar não sente falta de nada.

## Ritual de build nova

1. Exportar APK/Windows/Linux e atualizar o CHANGELOG.
2. Criar a Release com a tag da versão (ex.: `v0.9.1`) e as notas.
3. Anexar os arquivos da build.
4. Avisar: quem segue o repositório é notificado pelo próprio GitHub;
   o anúncio externo (Instagram etc.) sai junto, no mesmo dia.
