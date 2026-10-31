# Patches locais dos resources de terceiro

Recursos de terceiro entram **sem edição** (versão + SHA-256 em
`/opt/fivem/packages/SHA256SUMS`). Quando é preciso mexer, a mudança fica aqui
como patch, para poder ser reaplicada depois de atualizar o resource.

## Como aplicar

```bash
# 1. baixar/extrair a versão registrada em packages/SHA256SUMS
# 2. aplicar dentro da pasta do resource
cd "/opt/fivem/server-data/resources/[qbox]/qbx_idcard"
patch -p1 < $HOME/FIVEM/patches/qbx_idcard-f4c.patch

# 3. dono/permissao e restart
chown -R fivem:fivemadm .
fivem restart -y
```

## Índice

| Patch | Resource / versão | O que muda |
|---|---|---|
| `qbx_idcard-f4c.patch` | `Qbox-project/qbx_idcard` @ `6462f33` | pt-BR (rótulos, sexo), botão **X**, `Esc`/`Backspace` fechando, comando `/fecharcarteira`, fechamento garantido no unload/stop, dica de fechamento |
| `qbx_cityhall-f4c.patch` | `Qbox-project/qbx_cityhall` @ `9c1cd7a` | pt-BR (blip, documentos, empregos) e custo 0 dos documentos até a F4e (banco) |

## Regra

- Patch só entra se passar pelo checklist de `regra-cliente-servidor.md`.
- Patch tem que ser pequeno e legível: se virar reescrita, o certo é fork
  próprio versionado, não patch.
