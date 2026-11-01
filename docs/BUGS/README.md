# Bugs reais (sintoma → causa → correção)

Um arquivo por bug que apareceu no servidor de verdade. Não é backlog nem
ideia: é o que já quebrou e como se evita de novo.

Formato:

```md
# <sintoma em uma linha>

- Data: AAAA-MM-DD
- Fase/resource: f4c / qbx_idcard
- Sintoma: o que aparecia (log literal, F8, tela)
- Causa: por que acontecia (caminho:linha)
- Correção: o diff aplicado
- Como evitar: regra que passa a valer
- Fonte: `kb_get <id>` ou link
```

Se o mesmo erro reaparecer, atualize o arquivo em vez de criar outro e diga
que voltou. Depois de fechar um bug, rode `fivemkb ingest project` para o
acervo aprender.
