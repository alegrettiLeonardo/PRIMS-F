# R27.3 — Desaparecimento e reaparecimento conservativos da fase líquida

Critério definido antes das corridas: uma célula do riser deve poder (i) perder todo o líquido — `U₁ = 0` **exato**,
sem piso —, (ii) permanecer como gás puro por vários passos, (iii) voltar a receber líquido apenas por fluxo de face, e
(iv) o balanço global de massa líquida deve fechar no nível de arredondamento, com 0 kg entrando pelo topo.

## Evidência nas janelas (configuração completa, rótulo GFR; `fields.csv` nas saídas de 0,5 s)

| janela | células do riser que passam abaixo de 1e-10 | com zero exato em alguma saída | que voltam acima de 1e-3 | exemplo (célula, s) |
|---|---|---|---|---|
| T3C12 | 16 | 14 | 13 | 89 (66,63 m): 0,288 em t = 150,06 s → 0 exato em 157,28 s → 6,4e-3 em 165,01 s → 1,000 no fim |
| T3C06 | 18 | 17 | 13 | 87 (66,13 m): 0,287 → 0 exato em 139,69 s (4 saídas) → 3,7e-3 em 147,19 s → 0,9993 |
| T4C05 | 22 | 21 | 7 | 83 (65,15 m): 0,260 → 0 exato em 178,70 s (3 saídas) → 1,5e-2 em 188,65 s → 1,000 |
| demais | 10–28 | — | 1–11 | ver `CRITICAL_WINDOWS_ABLATION.csv` (colunas `riser_cells_emptied_below_1e-10`, `of_which_refilled_above_1e-3`) |

A mesma célula percorre, na mesma janela, **bifásico → gás monofásico exato → bifásico → líquido monofásico**. Em todas
as janelas concluídas: `top_liquid_inflow_kg = 0`; balanço de massa líquida ≤ 1e-10 kg, gás ≤ 1e-13 kg
(`run_status.txt`: `mass_balance_max_abs_*`).

## Mecanismo do reaparecimento

Não há operação especial: a célula com `e = 0` é um ponto ordinário da forma fatorada (Jacobiano regular), e o líquido
volta pelo fluxo de face da célula vizinha (frente de enchimento subindo, ou filme caindo). O limite de célula doadora
é unilateral — limita o que **sai** de uma célula, nunca o que entra.

## O que não foi testado

* Reaparecimento por fonte de massa (não existe fonte de massa no modelo).
* Problema de verificação independente com solução de referência (transições de Evje & Fjelde, citadas por
  Nascimento & Rosa 2024, Seç. 4.1.2–4.1.3): `NOT_RUN`.
* Desaparecimento/reaparecimento do **gás** em `U₂ = 0` exato com a restrição ativa (lado da R18): `NOT_RUN`.

`LIQUID_REAPPEARANCE = PASS` (nas janelas; verificação independente pendente).
