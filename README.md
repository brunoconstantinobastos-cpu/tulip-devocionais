# Tulip Devocionais

Aplicativo web para leitura e estudo de devocionais cristãs, escritas pelo Pr. Eliezer Martins da Costa Junior a partir de pregações ministradas em cultos vespertinos.

As devocionais aparecem em sequência (Dia 1, Dia 2…), sem data obrigatória de leitura. O app permite marcar dias como lidos, grifar trechos com cores, fazer anotações pessoais e ouvir o texto com a voz do aparelho. Pode ser instalado no celular e funciona sem internet.

## Estrutura

- `app/`: o site publicado (HTML, dados das devocionais, service worker, ícones)
- `ferramentas/extrair-devocionais.ps1`: gera `app/dados/devocionais.js` a partir dos PDFs originais, mais as correções aprovadas de `ferramentas/errata.json` (requer Poppler)
- `app/dados/apresentacao.js`: conteúdo da tela inicial (dedicatória do Pr. Eliezer e resumo da TULIP, com a fonte)
- `ferramentas/gerar-icones.ps1`: gera os ícones do app
- `ferramentas/servidor-local.ps1`: servidor para testar em `http://localhost:5173`

## Publicação

Cada envio para a branch `main` publica a pasta `app/` no GitHub Pages (`.github/workflows/pages.yml`).
Ao alterar o app ou o conteúdo, aumente `VERSAO` em `app/sw.js` para que os aparelhos recebam a atualização.

## Direitos

O texto das devocionais pertence ao autor e é publicado com a sua autorização. Grifos e anotações dos leitores ficam apenas no próprio aparelho de cada um.
