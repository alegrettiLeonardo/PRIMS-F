# R27.4 — Prontidão para a campanha dos 41 casos

`CAMPAIGN_41_CASES = BLOCKED` (não iniciada).

| requisito | estado |
|---|---|
| janelas críticas com topo gasoso | 10/10 (11/11) — atendido |
| T3C02 (SS1) preservado | ver `SS1_SS2_SS3_COMPARISON.csv` |
| SS2 desde t = 0 | não demonstrado (T4C06 INDETERMINATE na R27.3; não rodado nesta rodada) |
| SS3 desde t = 0 | não demonstrado: T3C11 para em 102,165 s (comutador C⁰ do fechamento estratificado); T3C12, T4C01 NOT_RUN |
| convergência espacial/temporal | NOT_RUN |
| custo | junção 57–96 % da CPU; T4C06 com topo gasoso 22 s de CPU por s simulado (R27.3) |
| ambiente | C: 5,68 GiB (piso 5 GiB), *pagefile* 29,7 GB — **reinício do Windows necessário** |

## Configuração candidata congelada (para quando os bloqueios caírem)

Fechamento do riser B1984 + VBHERM + `B1984` descendente + `SHI_PROFILE`; `recovery_root_test='BRACKET'`;
`junction_seal_flux_scale='ACOUSTIC'`; `outlet_backflow='GAS_RESERVOIR'` (controle: `LIQUID_RESERVOIR`);
`gas_limit_recovery='FACTORED'`; `liquid_flux_positivity='BOUND'`; `newton_liquid_update='ACTIVE_SET'`;
`junction_gas_reversal='MIRROR_H7R'`; N51; BE; Δt_max 0,0625 s; `tol_res` 1e-10; binário `prims_f_r274_d`.
Critérios físicos: classificador congelado da R26; `t_cap` 3600 s ou 12 períodos; checkpoints a cada 50 s;
interrupção pela guarda (piso 5 GiB) e por estagnação (avanço < 1e-5 s em 3600 s de parede).

## Ordem para desbloquear

1. Reiniciar o Windows (ação do usuário) e medir de novo C:/*pagefile*.
2. Tratar o comutador C⁰ do fechamento estratificado ao longo da curva acústica (variante C¹ da transição de atrito /
   fator interfacial — alteração constitutiva do oleoduto, requer autorização) e repetir T3C11 desde t = 0.
3. T4C06, T3C03, T3C12, T4C05, T4C01 desde t = 0 até `t_cap`; N101/N201 e Δt/4 do T3C02.
4. Jacobiano implícito das faces H4R/H7R (custo).
