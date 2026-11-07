# srv1_deathscreen

Tela de morte (NUI) do srv1. Abre quando o `qbx_medical` coloca o jogador em
**parada** (`LAST_STAND`) ou **morto** (`DEAD`), lendo o statebag
`qbx_medical:deathState`.

Enquanto aberta:

- o jogador **não anda, não atira, não abre inventário, telefone, radial, chat
  nem menu** (foco da NUI + controles desligados);
- **não fala e não ouve** (`pma-voice`: `disableProximity` + mute dos jogadores);
- **não interage** (`ox_target` desligado, `ox_inventory` fechado);
- o único caminho é **segurar E**: 5 s na parada (desistir) ou 1,2 s no IML
  (adiantar). Há também o botão **PEDIR SOCORRO** (reforça o alerta de EMS).

O `qbx_medical` continua dono de todo o fluxo (revive, IML, cemitério, bolsa de
itens). Este resource é só tela + bloqueio.

## Instalar

```bash
scripts/install-local.sh srv1_deathscreen
# o patch expõe o GiveUpLastStand/skipDeath usados pelo E:
cd "/opt/fivem/server-data/resources/[qbox]/qbx_medical"
patch -p1 < $HOME/FIVEM/patches/qbx_medical-f4o-tela-morte.patch
chown -R fivem:fivemadm .
fivem restart -y
```

Detalhes, roteiro de teste e limites: `docs/_lab/f4o-tela-de-morte.md`.
