# Decisões (ADR curta)

Uma decisão por arquivo, append-only. Não reescreva ADR aceita: se mudou,
crie outra e marque esta como `Substituída por ADR-00X`.

Formato:

```md
# ADR-00X — título curto

- Data: AAAA-MM-DD
- Status: aceita | substituída por ADR-00Y
- Contexto: o problema em 2 linhas
- Decisão: o que foi decidido
- Consequência: o que fica mais fácil e o que fica mais difícil
- Onde: caminho:linha que implementa
```

Notas antigas e mais longas continuam em `vault/03 - Decisoes/`.
