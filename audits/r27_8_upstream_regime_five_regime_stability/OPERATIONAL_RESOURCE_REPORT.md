# R27.8 — Relatório operacional de recursos

Todos os números vêm de corridas terminadas: a última linha de `steps.csv` e `run_status.txt`, coletadas por
`evidence/r278/tools/r278_resources.py`. Tabelas completas: `evidence/r278/resources/KR_q22_resources.csv` (K_R) e
`KG_q19_resources.csv` (K_E). Corridas em andamento não entram. Nada é extrapolado.

## 1. Máquina e regime de execução

- WSL2 (distro `weg-linux`, ext4 em VHDX no disco C: do Windows), gfortran, binários `prims_f_r278_*` com `-O2`.
- **Uma corrida pesada por vez** (filas `qNN.sh`). Os reprodutores fdiag curtos (segundos a minutos) rodaram em paralelo
  a uma corrida longa. Os tempos de parede de corridas que coincidiram com reprodutores têm uma incerteza de alguns por
  cento.
- Toda corrida longa roda sob `run_guarded.py`:
  - teto de parede: 60 000 s;
  - guarda de estagnação de custo (COST_STAGNATION): avanço de tempo simulado menor que 1e-5 s numa janela de 3600 s.

## 2. Custo das corridas K_R (q22, `prims_f_r278_k`)

| corrida | término | t final (s) | parede (s) | parede / s simulado | passos aceitos | rejeições | CPU da face da junção (s) | NATURAL repetições / aceitas | REFINE elevações | contrações |
|---|---|---|---|---|---|---|---|---|---|---|
| KR_T4C20_N51 | COMPLETED | 600 | 993 | 1,65 | 9 618 | 0 | 784 | 92 / 0 | 6 | 90 |
| KR_T3C02 | COMPLETED | 900 | 2 668 | 2,96 | 14 514 | 73 | 2 201 | 167 411 / 0 | 12 | 1 133 |
| KR_T3C12_N51 | COMPLETED | 600 | 2 602 | 4,34 | 12 965 | 1 545 | 2 106 | 249 187 / 0 | 512 | 71 772 |
| KR_T4C07_N51 | COMPLETED | 900 | 5 093 | 5,66 | 17 991 | 1 812 | 4 380 | 645 822 / 0 | 59 | 142 359 |
| KR_T4C03_N51 | COMPLETED | 900 | 5 397 | 6,00 | 14 994 | 281 | 4 899 | 968 286 / 0 | 896 | 313 113 |
| KR_T4C07_N51_DT2 | COMPLETED | 900 | 6 658 | 7,40 | 28 891 | 35 | 5 792 | 1 384 533 / 0 | 64 | 125 537 |
| KR_T4C07_N101 | COMPLETED | 900 | 7 798 | 8,66 | 33 678 | 6 085 | 5 545 | 627 614 / 0 | 66 | 128 196 |
| KR_T4C18_N51 | COMPLETED | 600 | 5 395 | 8,99 | 9 618 | 0 | 5 094 | 1 209 628 / **1 199 769** | 852 | 480 310 |
| KR_T4C07_N201 | COMPLETED | 900 | 21 950 | 24,4 | 70 208 | 13 949 | 13 050 | 6 109 107 / 0 | 330 | 300 581 |
| KR_T4C07_N51_DT4 | 9623 PREPARE_DISSIPATION | 674,10 | 7 939 | 11,78 | 43 183 | 15 | 6 892 | 1 891 540 / 0 | 74 | 100 409 |
| KR_T3C17_N51 | COST_STAGNATION | 284,42 | 9 738 | 34,2 | 4 579 | 21 | — | — | — | — |
| KR_T3C17_N51_DT2 | COST_STAGNATION | 260,58 | 10 369 | 39,8 | 8 362 | 19 | — | — | — | — |
| KR_T3C17_N101 | COST_STAGNATION | 260,53 | 10 647 | 40,9 | 4 194 | 18 | — | — | — | — |
| KR_T3C11 | COST_STAGNATION | 97,10 | 9 672 | 99,6 | 1 601 | 29 | — | — | — | — |

Corridas encerradas pelo guard não escrevem `run_status.txt`, então os contadores ficam vazios. Gráfico:
[plots/performance_KR.png](plots/performance_KR.png).

**Total de parede da q22 até a N201:** 106 919 s (29,7 h), para 14 corridas, sem contar o portão de regressão.

## 3. Onde o tempo vai

1. **Face da junção (H4/H7).** Nas corridas completas em N51 e N101, `junction_face_cpu_s` responde por **71–94 % da
   parede**. Por exemplo, KR_T4C07_N51 gasta 4 380 de 5 093 s, e KR_T4C18_N51, 5 094 de 5 395 s. Em N201 a fração cai
   para 59 % (13 050 de 21 950 s), porque o custo das células cresce com N. Por isso, a otimização da H4 (P6.5)
   é a única alavanca de desempenho relevante. Não houve otimização nesta rodada:
   [H4_OPTIMIZATION_N401](H4_OPTIMIZATION_N401.md).
2. **Repetições NATURAL** (§3.7 de CRITICAL_FAILURES). São de 1e5 a 2e6 por corrida, e só a T4C18 aceita alguma
   (1 199 769). Nas demais, toda repetição é recusada, porque as peças naturais diferem das congeladas: é trabalho
   gasto sem efeito no resultado. Um filtro barato, que testasse as peças naturais *antes* da recuperação, eliminaria
   esse custo sem mudar nenhuma decisão. Fica como candidato de otimização, não implementado.
3. **REFINE.** Os custos pontuais são altos (RKK_17N101_NR: 1 604 s de parede para 23 s simulados, §3.8), mas nas
   corridas K_R completas as elevações são poucas (6 a 896).
4. **Paradas por estagnação (MODEL_DOMAIN_LIMIT).** No K_R, as quatro paradas de domínio (T3C11 e T3C17 ×3) terminam
   pela guarda de estagnação, e não por falha do solver. As repetições NATURAL e as elevações REFINE mantêm o passo vivo
   com Δt → 0. Cada uma custa **~3600 s de parede depois do último avanço**, ~4 h no total. Em K_E, a mesma parada de
   T3C11 terminava em 1 125 s com 6000/1623. Isto é custo operacional, não erro de resultado. Uma regra de parada por
   Δt mínimo com diagnóstico encurtaria o custo, mas não foi implementada nesta rodada.

## 4. K_R contra K_E, mesmas corridas completas (parede)

| caso | K_E (s) | K_R (s) | diferença |
|---|---|---|---|
| T4C20_N51 | 1 175 | 993 | −15 % |
| T3C02 | 2 851 | 2 668 | −6 % |
| T3C12_N51 | 2 373 | 2 602 | +10 % |
| T4C07_N51 | 4 743 | 5 093 | +7 % |
| T4C03_N51 | 4 747 | 5 397 | +14 % |

Os passos aceitos são praticamente iguais (diferença ≤ 0,5 %). A diferença de parede, entre −15 % e +14 %, vem das
repetições NATURAL e da variação de carga da máquina. Não há repetições suficientes para separar as duas.

## 5. Escala com malha e passo (T4C07, K_R, 900 s)

| nível | parede (s) | passos | parede / passo (s) |
|---|---|---|---|
| N51, Δt 0,0625 | 5 093 | 17 991 | 0,283 |
| N101, Δt 0,0625 | 7 798 | 33 678 | 0,232 |
| N51, Δt 0,03125 | 6 658 | 28 891 | 0,230 |
| N51, Δt 0,015625 (até 674 s) | 7 939 | 43 183 | 0,184 |
| N201, Δt 0,0625 | 21 950 | 70 208 | 0,313 |

A parede por passo quase não muda de N51 a N201: o custo por passo é dominado pela face da junção, que não depende de
N. A parede total cresce como o número de passos, ou seja, ~N, porque o Δt efetivo cai com Δx
([SS2_T4C07_CONVERGENCE](SS2_T4C07_CONVERGENCE.md) §2.2). De N101 para N201, ela cresce 2,8 vezes. O perfilamento dedicado N51 → N401 está em
[H4_OPTIMIZATION_N401](H4_OPTIMIZATION_N401.md) §2.

## 6. Armazenamento

- Resultados da R27.8 (`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278`): 4,4 GB no ext4 do WSL, com 754 GB livres.
- Disco C: do Windows, onde está o VHDX: **17 GB livres**. Fica abaixo dos 20 GiB preferidos e acima do alerta de
  10 GiB. A crise de disco de 2026-12-04 matou o par T3C02_H da regressão da q21, que foi refeito na q22.
- Nada foi limpo nesta etapa. Pagefile, VHDX e fstrim não foram tocados, por restrição permanente.
- Por corrida: 15–300 MB, sendo `fields.csv` o maior arquivo.
