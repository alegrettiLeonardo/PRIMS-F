# R27.2 — Selo líquido: formação, bloqueio, refluxo, ruptura, recessão

Fechamento V6 + `SHI_PROFILE` (limite gasoso), corridas próprias desde t = 0 (estado estacionário do próprio fechamento,
`initial_u_file=''`) e janelas críticas da ablação. Contadores `seal_events` / `unseal_events` do `run_status.txt` —
desde t = 0 são contagens da corrida (nas janelas a partir de fixtures eram cumulativos da corrida original).

| etapa | evidência | situação |
|---|---|---|
| 1. formação | T3C02: 12 selos (reservatório líquido e gasoso, idênticos); T3C11: 8; T3C12: 8; T4C06: 3 | QUALIFIED nos casos rodados |
| 2. crescimento / 3. bloqueio de gás | classificador congelado da R26: T3C02 "bloqueado em todo ciclo", golfada 28,9 m > s_t = 12,55 m (SS1); T3C11 bloqueado, 8,6 m (SS2); T3C12 bloqueado, 20 m (SS1) | QUALIFIED como mecanismo; a classe obtida difere da experimental em T3C11 e T3C12 (`SS1_SS2_SS3_READINESS.md`) |
| 4. refluxo pela junção | 98–174 registros com `G_l* < 0` por janela da família B e A (`JUNCTION_LAMBDA2_TRANSITION.md` § 3), até 94 % de `j*` em T4C06 | QUALIFIED (`λ₂ > 0`) |
| 5. penetração de gás / 6. ruptura | T3C02: 11 rupturas; T3C11: 7; T3C12: 7; T4C06: 2 | QUALIFIED nos casos rodados |
| 7. recessão (queda do líquido no riser depois da ruptura) | presente em todos os ciclos; no topo, a queda do líquido é o regime em que a conexão importa: com conexão submersa o líquido do separador entra (T3C11: 81,9 kg em 600 s; T3C12: 91,3 kg em 900 s; T4C06: 44,9 kg em 600 s); com conexão exposta e topo esvaziando, o solver para (`GAS_RESERVOIR_QUALIFICATION.md`) | PARTIAL: resolvida com líquido disponível no topo; sem ele, bloqueada pelo esvaziamento da célula |
| 8. reaparecimento | novos selos a cada ciclo (contagens acima) | QUALIFIED nos casos rodados |
| 9. mudança de configuração característica | junção: só `λ₂ > 0` (sem configuração para `λ₂ ≤ 0`); topo: tratada pelo acoplamento cinemático | PARTIAL |

Na referência SS1 (T3C02) o topo nunca inverte: reservatório gasoso e líquido dão resultados idênticos (T = 79,5 s,
A = 0,208 bar, 12/11 selos), sem líquido entrando pelo topo — o ciclo completo de formação, bloqueio, produção, sopro e
recessão é atravessado com o contorno fisicamente plausível.

Transporte reverso de bolhas no oleoduto: não ocorre nas corridas (nenhum `λ₂ ≤ 0` na junção com V6/SHI_PROFILE); o
fechamento para isso não existe (H9).

`SEAL_FORMATION = QUALIFIED`, `SEAL_RUPTURE = QUALIFIED`, `SEAL_RECESSION = PARTIAL`.
