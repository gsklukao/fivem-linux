# npwd: celular abre o foco da NUI mas a tela fica vazia

Data: 07/11/2026 · resource `npwd` 3.15.1-beta.2 (release) · cliente Windows

## Sintoma

`F1`/`/phone` → o jogo libera o mouse (foco da NUI muda), mas **nada
renderiza**: sem frame, sem ícones, sem app. No console F8 do cliente:

```
TypeError: Cannot read properties of undefined (reading 'value')
    at .../assets/index-ebf41f23.js (nde)
```

## Causa

`config.json` tinha `general.defaultLanguage = "ptbr"`.

A NUI monta os idiomas disponíveis em `ko.languages` e resolve o valor com
`languages.find(l => l.value === config.general.defaultLanguage)`. No bundle
**3.15.1** essa lista tem `en, es, fr, no, pl, ba, pt, hu, cs, nl, da, de, fi,
it, id, zhcn, zhtw, ru, sv, tr, lt` — **`ptbr` não está nela**. (`ptbr`
existe apenas no mapa de traduções `V1e`; é um resquício do fonte, não uma
opção válida do seletor.)

Resultado: `settings.language` vira `undefined` e o componente que aplica o
i18n faz `t.language.value` → exceção na raiz do React → árvore inteira
desmontada → NUI em branco. O `SetNuiFocus` do client não depende da NUI,
por isso o mouse aparece solto.

## Correção

`config.json` → `"defaultLanguage": "pt"` (patch `npwd-f4j-config.patch`).
Sem mexer em `dist/html`.

Depois de mexer em qualquer config do npwd: `restart npwd` e, se o cliente
já tinha cacheado a NUI antiga, `F8` → `nui_devtools`/limpar
`%LOCALAPPDATA%\FiveM\FiveM.app\data\nui-storage` (ou `cache` do FiveM).

## Como evitar

- Validar idioma contra `ko.languages` do build, não contra os arquivos de
  `locale/` do fonte: o release compila um subconjunto.
- Esse tipo de erro não aparece no log do servidor (é cliente). Para
  diagnosticar NUI sem jogador, servir `dist/html` por HTTP e abrir com
  Chromium headless, stubando `GetParentResourceName` e reescrevendo
  `fetch('https://cfx-nui-<res>/config.json')` — foi assim que o erro saiu.
