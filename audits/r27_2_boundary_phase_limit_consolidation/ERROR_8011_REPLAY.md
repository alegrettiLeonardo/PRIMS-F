# R27.2 — Estados 8011 reavaliados com os fechamentos de limite gasoso

## Replay de estado (espelho Python independente)

`evidence/scripts/r272_closure.py replay` sobre os últimos estados aceitos das corridas FA2_T4C01_BRACKET e
FA2_T4C05_BRACKET da R27 (os estados que levaram ao 8011): leitura própria do `checkpoint.dat`, inversão própria da EOS,
recuperação de `j` por varredura em [−60, 60] m/s com cada fechamento (as variáveis conservativas são as mesmas — é um
replay com mudança constitutiva), classificação pelo feixe completo.

| fechamento | T4C01: células não hiperbólicas | raízes múltiplas | `min ε/ρ_l` | T4C05: não hiperbólicas | raízes múltiplas | `min ε/ρ_l` |
|---|---|---|---|---|---|---|
| BBN LINEAR (controle R27) | **100** | 95–106 | −0,0000 | **100** | 95–106 | −0,0001 |
| BBN LINEAR + SHI_PROFILE | — | — | 0,104 | — | — | 0,104 |
| BBN STEP + SHI_PROFILE | — | — | 0,104 | — | — | 0,104 |
| B1984 VBHERM DOWN + SHI_PROFILE | — | — | 0,170 | — | — | 0,170 |
| B1984 SMOOTH DOWN + SHI_PROFILE | — | — | 0,170 | — | — | 0,170 |
| SHI2005 | — | — | 0,102 | — | — | 0,102 |

O controle reproduz a R27.1 (célula 100 com α = 0,8395 acima de α_c). Com qualquer limite gasoso a mesma célula tem
`ε/ρ_l` ≥ 0,10 — longe de zero — e todas as células têm raiz única.

## Nas corridas (`ABLATION_MATRIX.csv`)

| fixture | controle R27 | V6 + SHI_PROFILE, contorno legado | V6 + SHI_PROFILE + reservatório líquido | V6 + SHI_PROFILE + reservatório gasoso |
|---|---|---|---|---|
| T4C01 | 8011 em +19,1 s | conclui +30 s | conclui +30 s | 3090 em +3,5 s (esvaziamento do topo) |
| T4C05 | 8011 em +14,6 s | 6000 em +0,02 s (topo) | conclui +30 s | 6000 em +0,6 s (topo) |

Nenhuma corrida com limite gasoso termina em 8011. As que param, param no contorno do topo (sem líquido disponível) ou no
esvaziamento da célula do topo — outro mecanismo.

`ERROR_8011 = RESOLVED` no nível do estado (o mecanismo `α C0 > 1` deixa de existir com o limite gasoso); nas janelas
transientes o 8011 não reaparece, mas as janelas com reservatório gasoso não chegam ao fim por outra causa.
