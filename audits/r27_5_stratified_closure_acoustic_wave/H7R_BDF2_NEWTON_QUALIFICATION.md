# R27.5 — Newton da H7R com BDF2 (T3C05)

## Reprodução e denominador

R27.4: "167 falhas em 320 tentativas" = `junction_h7r_tries_solutions_fail_solve_eig_wave_lambda2pos` → 320 chamadas
de `t1s_h7r` (cada vez que a ponte H7 é admissível do lado do oleoduto mas `u_g(U_M) < 0`), 153 soluções, 167 falhas
do Newton de seis incógnitas (`h7r_solve`), 0 falhas de autoestrutura ou de configuração. Taxa 52,2 % por tentativa —
inclui as faces avaliadas em propostas de Newton recusadas e em diferenças do Jacobiano.

## Diagnóstico (`dbg18`, binário com impressão das falhas)

Todas as falhas observadas têm **status 1624** (60 iterações sem convergência), com o resíduo escalado estacionado em
~3e-5 em todas as componentes. Estado final típico: `U₂_A` ≈ 4–6e-7 (ponte quase sem gás), `s` ≈ −20 a −22 (adim.:
a frente acompanha o gás do oleoduto escoando para montante), `U₁_A` ≈ 0,9998.

Causa (hipótese D/C das listadas: escalonamento → mau condicionamento): a linha de gás do resíduo era escalada só por
`max(|F_g|)` ≈ 1e-7 — mas o fluxo de gás recuperado pelos fechamentos carrega erro de arredondamento relativo ao fluxo
**da mistura** (as velocidades vêm da quantidade de movimento da mistura). Exigir 1e-13 de um fluxo conhecido a ~1e-16
do fluxo de líquido é inatingível: o Newton estaciona. É o mesmo argumento já usado no teste de aceitação da face H4
(`max(|F_g|, |F_1|)`).

## Correção (opt-in)

`junction_h7r_scale='MIXTURE'` (padrão `'GAS'` = R27.4): escalas das linhas de gás do resíduo H7R
`max(|F_g|, |F_1|)`. Tolerâncias inalteradas; o histórico BDF2 não é descartado.

## Resultados

Ver `CRITICAL_WINDOWS_BE_BDF2.csv` (rótulos H2M = BDF2 + `MIXTURE` com `PIECEWISE`; I2M = BDF2 + `MIXTURE` +
`INTEGRAL`, **não executado** — parada de emergência por espaço em C:).

| janela BDF2 | R27.4 (`GAS`) | R27.5 H2M (`MIXTURE`) |
|---|---|---|
| T4C06 | concluída | concluída |
| T4C01 | concluída (1 H7R) | concluída (1 H7R) |
| T3C12 | concluída | concluída |
| T3C05 | 9621 em 44,707 s; H7R 320 tentativas / 153 soluções / **167 falhas** (52 %) | **9624** em 44,703 s; H7R 86 / 82 / **4 falhas** (4,7 %) |

O Newton da H7R deixou de ser a causa: a nova parada (9624) ocorre 4 ms antes, com o Newton da face convergindo; a
causa da 9624 nesse estado não foi investigada nesta rodada (sem corridas após a parada de emergência).

`H7R_BDF2_NEWTON = PARTIAL` (falhas do Newton H7R 52 % → 4,7 % por tentativa; janela T3C05 continua sem concluir);
`H7R_NEWTON_FAILURE_RATE = 4/86`; `CRITICAL_WINDOWS_BDF2 = 3/4`.

Controle BE: o rótulo HP (configuração da R27.4 no binário final) reproduz a janela T3C05 da R27.4 (concluída, 283/289).
