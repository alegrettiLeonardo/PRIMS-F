# R27.7 — Classificador dos cinco regimes (congelado antes das simulações)

Ferramenta: [`r277_classify5.py`](../../validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/r277_classify5.py)
(sha256 `3ffa0d22…`). Critérios: `evidence/r277/criteria/CRITERIA_R277_FIVE_REGIME.json`, cujo hash do dicionário
é **`49f92667d70eec3e798cdae419a96c71c0b236939d585954e4e829d70fe422b3`**. Ele foi congelado em 2026-12-02,
antes de qualquer execução V5_/C5_ ter produzido dados, e todo resultado carrega esse hash.

## Categorias

`STABLE | OSC | SS1 | SS2 | SS3 | INDETERMINATE`. `FAIL`, `RUNNING`, `NOT_RUN`, `OUT_OF_DOMAIN` e `BLOCKED` são
estados de execução, **não** regimes: uma execução que não termina recebe `SIMULATED_REGIME = NONE`. O comportamento
anterior à parada é informado em `pre_stop_behaviour`, apenas como informação, e nunca entra na matriz de confusão.

## Definições físicas (Baliño, Burr & Nemoto 2010, §1, após Wordsworth et al. 1998)

| Regime | Definição experimental | Critério computável (janela [max(0,25 t_f, 150 s), t_f]) |
|---|---|---|
| STABLE (SF, PF, SLUG, BF) | sem flutuação na escala do riser | p-p de P_b no último quarto < 0,005 bar, sem crescimento e sem bloqueio da base |
| SS1 | bloqueio da base do riser; golfada ≥ comprimento do riser; P_max = coluna hidrostática | últimos 5 ciclos sustentados **todos** bloqueados (bloqueio ≥ max(1 % T, 1 s)), L_s ≥ s_t = 12,5463 m |
| SS2 | bloqueio com golfada < riser; penetração intermitente de gás | idem, L_s < s_t |
| SS3 | penetração **contínua** de gás na base, cíclica, com blowdown | últimos 5 ciclos **nunca** bloqueados e todos com blowdown: líquido expelido do riser por ciclo ≥ 30 % do máximo do ciclo |
| OSC | flutuações cíclicas de pressão **sem** o blowdown vigoroso espontâneo | últimos 5 ciclos nunca bloqueados e nenhum com blowdown ≥ 30 % |
| INDETERMINATE | — | menos de 5 ciclos na janela; oscilação decaindo (p-p do último quarto < 0,5 × o anterior); assinaturas mistas |

L_s é a integral de j_l no topo durante o bloqueio (BBN p. 656); o bloqueio é vazão de gás na base ≤ 1e-4 × a média
da entrada. Um ciclo-limite convergido (5 ciclos com ΔT ≤ 1 % e ΔA ≤ 2 %) é informado em `limit_cycle_converged`,
mas **não** é exigido para atribuir o regime. A exigência da R26 classificava como "OSCILLATORY" (não assentado)
qualquer oscilação quase periódica, o que impedia reconhecer OSC, que é tipicamente modulada (BBN Fig. 18).

O modelo 1-D de BBN não separa SS3 de OSC (p. 657). Aqui, a separação é o indicador de blowdown (fração do
inventário de líquido do riser expelida por ciclo). O limiar de 30 % foi fixado antes das simulações. Não houve
estudo de sensibilidade antes do congelamento, e nenhum limiar foi alterado depois.

## Qualificação do classificador em dados históricos (não R27.7)

Aplicado às execuções da campanha R26 (`M26_*`, fechamento fixo, N51, BE) e à referência R27.6 de T3C02, ver
`evidence/r277/classifier/HISTORICAL_R26_M26.json` e `classifier/hist/`:

| Experimental \ simulado | STABLE | OSC | SS1 | SS2 | SS3 | INDET. | FAIL | sem status | NOT_RUN |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| STABLE (7) | 5 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |
| OSC (20) | 2 | 0 | 1 | 5 | 0 | 0 | 3 | 2 | 7 |
| SS1 (9) | 0 | 0 | 3 | 0 | 0 | 0 | 4 | 0 | 2 |
| SS2 (5) | 0 | 0 | 0 | 1 | 0 | 0 | 3 | 1 | 0 |
| SS3 (13) | 0 | 0 | 0 | 0 | 0 | 0 | 9 | 0 | 4 |

- T3C02 (referência SS1): SS1, T 77,80 s (R26) / **79,48 s** (R27.6 `QR_k_T3C02_H`), L_s 28,9 m: coerente com a
  referência congelada.
- Na baseline R26, todos os casos completos com experimento STABLE são classificados STABLE (5/5), e os casos SS1
  completos são SS1 (3/3).
- **Nenhum caso OSC é reproduzido**: os 8 OSC completos saem SS2 (5), STABLE (2) ou SS1 (1). O modelo de BBN também
  prevê bloqueio (x_max > 0) em vários desses casos (Tabelas 3–5). Isso caracteriza o domínio do modelo, não um
  defeito do classificador.
- Nenhum caso SS3 termina na baseline (9 FAIL, 4 NOT_RUN da Tabela 5).

"Sem status" designa execuções R26 interrompidas pela guarda sem `run_status.txt` (T3C17, T3C19, T4C07); elas
aparecem como `RUNNING` no JSON.
